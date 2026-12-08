import dataclasses
import difflib
import hashlib
import json
import os
import re
import subprocess
import sys

import click

CACERT_PATH = "@cacert@"
CRANE_PATH = "@crane@"
GIT_PATH = "@git@"
GT_PATH = "@gt@"
NIX_PATH = "@nix@"

PLATFORMS = {("linux", "amd64"), ("linux", "arm64")}

STORE_PREFIX = re.compile(r"^/nix/store/[^/]+/")

SEMVER = re.compile(
    r"^v?(\d+)(?:\.(\d+))?(?:\.(\d+))?(?:-([0-9A-Za-z.-]+))?(?:\+[0-9A-Za-z.-]+)?$"
)

DISCOVER_EXPR = """
let
  ps = (builtins.getFlake "@root@").packages.${builtins.currentSystem};
in
builtins.listToAttrs (
  map (n: {
    name = n;
    value = ps.${n}.ociImage;
  }) (builtins.filter (n: ps.${n} ? ociImage) (builtins.attrNames ps))
)
"""


@dataclasses.dataclass
class Image:
    attr: str
    pname: str
    image_name: str
    tag: str
    tag_pattern: str | None
    tag_prefix: str
    upstream_digest: str
    lock: str


@dataclasses.dataclass
class Result:
    image: Image
    status: str
    latest: str | None = None
    message: str = ""


class EmptyIndex(ValueError):
    """Docker Hub can push a tag's index before any platform images land in it."""


def log(message: str) -> None:
    print(message, file=sys.stderr)


def run(cmd: list[str], **kwargs) -> subprocess.CompletedProcess:
    log(f"+ {' '.join(cmd)}")
    result = subprocess.run(cmd, capture_output=True, text=True, check=False, **kwargs)
    if result.returncode != 0 and result.stderr:
        log(result.stderr.rstrip())
    result.check_returncode()
    return result


def parse_version(
    raw: str, prefix: str = ""
) -> tuple[tuple[int, int, int], str | None] | None:
    if not raw.startswith(prefix):
        return None
    m = SEMVER.match(raw[len(prefix) :])
    if not m:
        return None
    major, minor, patch, suffix = m.groups()
    return (int(major), int(minor or 0), int(patch or 0)), suffix


def select_version(candidates: list[str], current: str, prefix: str = "") -> str | None:
    """Follow the numbers, never the suffix.

    A tag's suffix identifies the image variant -- redis "8.10.1-alpine" and docker
    "29.8.1-dind" are different images from "8.10.1" and "29.8.1", not newer ones. So a
    candidate only qualifies when its suffix matches the pinned tag exactly. A pin on a
    numbered prerelease such as "-beta1" therefore never advances to "-beta2"; failing to
    update beats switching channels.
    """
    parsed_current = parse_version(current, prefix)
    if parsed_current is None:
        return None
    _, suffix = parsed_current

    valid = [
        (raw, parsed)
        for raw, parsed in ((raw, parse_version(raw, prefix)) for raw in candidates)
        if parsed is not None and parsed[1] == suffix
    ]
    if not valid:
        return None
    # "1.38" and "1.38.0" parse equal; prefer the more specific tag.
    return max(valid, key=lambda item: (item[1][0], item[0].count(".")))[0]


def discover(repo_root: str) -> list[Image]:
    cmd = [
        NIX_PATH,
        "eval",
        "--json",
        "--impure",
        "--expr",
        DISCOVER_EXPR.replace("@root@", repo_root),
    ]
    data = json.loads(run(cmd).stdout)
    return [
        Image(
            attr=attr,
            pname=info["pname"],
            image_name=info["imageName"],
            tag=info["tag"],
            tag_pattern=info.get("tagPattern"),
            tag_prefix=info.get("tagPrefix") or "",
            upstream_digest=info["upstreamDigest"],
            lock=STORE_PREFIX.sub("", info["lock"]),
        )
        for attr, info in sorted(data.items())
    ]


def crane_tags(image_name: str) -> list[str]:
    result = run([CRANE_PATH, "ls", image_name])
    return [line.strip() for line in result.stdout.splitlines() if line.strip()]


def crane_digest(image_name: str, tag: str) -> str:
    return run([CRANE_PATH, "digest", f"{image_name}:{tag}"]).stdout.strip()


def crane_manifest(image_name: str, digest: str) -> dict:
    return json.loads(run([CRANE_PATH, "manifest", f"{image_name}@{digest}"]).stdout)


def resolve_latest(images: list[Image]) -> list[Result]:
    results = []
    for image in images:
        try:
            candidates = crane_tags(image.image_name)
        except (OSError, subprocess.CalledProcessError) as err:
            results.append(Result(image, "error", None, str(err)))
            continue
        if image.tag not in candidates:
            results.append(
                Result(
                    image,
                    "error",
                    None,
                    f"pinned tag {image.tag} is no longer published",
                )
            )
            continue
        if image.tag_pattern:
            # Upstreams like Jellyfin publish date-stamped nightlies alongside
            # releases; those parse as a huge semver major, so limit the field.
            candidates = [
                raw for raw in candidates if re.fullmatch(image.tag_pattern, raw)
            ]
        latest = select_version(candidates, image.tag, image.tag_prefix)
        if latest is None:
            results.append(Result(image, "error", None, "no usable tag published"))
            continue
        results.append(classify(image, latest))
    return results


def classify(image: Image, latest: str) -> Result:
    old_parsed = parse_version(image.tag, image.tag_prefix)
    latest_parsed = parse_version(latest, image.tag_prefix)
    if old_parsed is None:
        return Result(image, "skipped", latest, "unparseable pinned tag")
    if latest_parsed is None:
        return Result(image, "skipped", latest, "unparseable published tag")
    if latest_parsed[0] < old_parsed[0]:
        return Result(image, "skipped", latest, "refusing downgrade")
    if latest == image.tag:
        return Result(image, "up-to-date", latest)
    return Result(image, "update", latest)


def canonical_json(value) -> str:
    """Must match Nix's builtins.toJSON byte for byte."""
    return json.dumps(value, sort_keys=True, separators=(",", ":"), ensure_ascii=False)


def trim_index(root: dict) -> dict:
    if not root["manifests"]:
        raise EmptyIndex("upstream index is empty")
    kept = {
        m["digest"]
        for m in root["manifests"]
        if (m.get("platform", {}).get("os"), m.get("platform", {}).get("architecture"))
        in PLATFORMS
    }
    if not kept:
        raise ValueError("index has none of the mirrored platforms")
    manifests = [
        m
        for m in root["manifests"]
        if m["digest"] in kept
        or m.get("annotations", {}).get("vnd.docker.reference.digest") in kept
    ]
    return {**root, "manifests": manifests}


def build_single_lock(image_name: str, tag: str, digest: str) -> dict:
    """A bare manifest is mirrored byte for byte, so its digest stays upstream's."""
    raw = run([CRANE_PATH, "manifest", f"{image_name}@{digest}"]).stdout
    root = json.loads(raw)
    config = json.loads(
        run([CRANE_PATH, "blob", f"{image_name}@{root['config']['digest']}"]).stdout
    )
    platform = (config.get("os"), config.get("architecture"))
    if platform not in PLATFORMS:
        raise ValueError(f"{image_name}@{digest} is {'/'.join(map(str, platform))}")
    return {
        "tag": tag,
        "upstreamDigest": digest,
        "digest": digest,
        "manifests": [digest],
        "blobs": [root["config"]["digest"]]
        + [layer["digest"] for layer in root.get("layers", [])],
        "manifest": {
            "mediaType": root["mediaType"],
            "size": len(raw.encode()),
            "platform": {"os": platform[0], "architecture": platform[1]},
        },
    }


def build_lock(image_name: str, tag: str, upstream_digest: str) -> dict:
    root = crane_manifest(image_name, upstream_digest)
    if "manifests" not in root:
        return build_single_lock(image_name, tag, upstream_digest)
    index = trim_index(root)
    digest = "sha256:" + hashlib.sha256(canonical_json(index).encode()).hexdigest()
    manifests = [m["digest"] for m in index["manifests"]]

    blobs: list[str] = []
    seen: set[str] = set()
    for child_digest in manifests:
        child = crane_manifest(image_name, child_digest)
        candidates = [child["config"]["digest"]]
        candidates += [layer["digest"] for layer in child.get("layers", [])]
        for candidate in candidates:
            if candidate not in seen:
                seen.add(candidate)
                blobs.append(candidate)

    return {
        "tag": tag,
        "upstreamDigest": upstream_digest,
        "digest": digest,
        "manifests": manifests,
        "blobs": blobs,
        "index": index,
    }


def git(*args: str) -> str:
    return run([GIT_PATH, *args]).stdout.strip()


def gt(*args: str) -> str:
    return run([GT_PATH, *args]).stdout.strip()


def apply_image(image: Image, new_tag: str, dry_run: bool, push: bool) -> Result:
    new_digest = crane_digest(image.image_name, new_tag)
    lock = (
        json.dumps(build_lock(image.image_name, new_tag, new_digest), indent=2) + "\n"
    )

    with open(image.lock, "r") as f:
        original = f.read()

    message = f"{image.pname}: {image.tag} -> {new_tag}"

    if dry_run:
        sys.stdout.writelines(
            difflib.unified_diff(
                original.splitlines(keepends=True),
                lock.splitlines(keepends=True),
                fromfile=image.lock,
                tofile=image.lock,
            )
        )
        return Result(image, "update", new_tag, message)

    with open(image.lock, "w") as f:
        f.write(lock)

    if not push:
        return Result(image, "updated", new_tag, message)

    git("add", "--", image.lock)
    git("commit", "--message", message, "--", image.lock)

    branch = f"update-{image.attr}"
    git("push", "--force", "origin", f"HEAD:refs/heads/{branch}")
    if gt("pr", "list", "--head", branch, "--json", "number", "--jq", "length") == "0":
        gt(
            "pr",
            "create",
            "--no-input",
            "--assignee",
            "merge-bot",
            "--base",
            "main",
            "--head",
            branch,
            "--title",
            f"Update {image.attr}",
            "--body",
            message,
        )
    return Result(image, "opened", new_tag, message)


def report(results: list[Result]) -> None:
    width = max((len(r.image.attr) for r in results), default=10)
    for r in sorted(results, key=lambda r: (r.status, r.image.attr)):
        note = ""
        if r.message and r.status in ("error", "skipped"):
            note = f"  ({r.message.splitlines()[0]})"
        log(
            f"{r.image.attr:<{width}}  {r.image.tag:>12} -> "
            f"{r.latest or '-':<12} {r.status}{note}"
        )
    counts: dict[str, int] = {}
    for r in results:
        counts[r.status] = counts.get(r.status, 0) + 1
    log(", ".join(f"{n} {status}" for status, n in sorted(counts.items())))


def write_github_summary(results: list[Result]) -> None:
    path = os.environ.get("GITHUB_STEP_SUMMARY")
    changed = [r for r in results if r.status != "up-to-date"]
    if not path or not changed:
        return
    rows = ["| image | current | latest | status |", "| --- | --- | --- | --- |"]
    for r in sorted(changed, key=lambda r: (r.status, r.image.attr)):
        rows.append(
            f"| {r.image.attr} | {r.image.tag} | {r.latest or '-'} | {r.status} |"
        )
    with open(path, "a") as f:
        f.write("\n".join(rows) + "\n")


def init_lock(image_ref: str, lock_path: str) -> None:
    """Accepts <imageName>:<tag> or <imageName>:<tag>@<digest>.

    Pass the upstream index digest to pin exactly what is deployed; tags move, so
    resolving one here can pick up content the cluster has never run.
    """
    ref, _, digest = image_ref.partition("@")
    image_name, _, tag = ref.rpartition(":")
    if not image_name or not tag:
        raise ValueError(f"expected <imageName>:<tag>[@<digest>], got {image_ref}")
    if not digest:
        digest = crane_digest(image_name, tag)
    lock = json.dumps(build_lock(image_name, tag, digest), indent=2) + "\n"
    with open(lock_path, "w") as f:
        f.write(lock)
    log(f"wrote {lock_path} for {image_name}:{tag} at {digest}")


@click.command()
@click.option(
    "--init",
    "init_ref",
    metavar="IMAGE:TAG",
    help="Generate a lockfile for an image not yet packaged.",
)
@click.option(
    "--lock",
    "lock_path",
    metavar="PATH",
    help="Lockfile to write with --init.",
)
@click.option("--only", multiple=True, help="Limit to these attributes.")
@click.option("--dry-run", is_flag=True, help="Print the diff instead of applying it.")
@click.option("--push", is_flag=True, help="Commit, push, and open one PR per image.")
@click.option("--write", is_flag=True, help="Edit files without committing.")
def main(init_ref, lock_path, only, dry_run, push, write):
    os.environ.setdefault("SSL_CERT_FILE", CACERT_PATH)

    if init_ref:
        if not lock_path:
            raise click.UsageError("--init requires --lock")
        init_lock(init_ref, lock_path)
        return

    images = discover(os.getcwd())
    if only:
        images = [i for i in images if i.attr in set(only)]
    log(f"discovered {len(images)} images")

    results = resolve_latest(images)

    if dry_run or write or push:
        base = git("rev-parse", "HEAD") if push else None
        applied = []
        for result in results:
            if result.status != "update":
                applied.append(result)
                continue
            try:
                applied.append(apply_image(result.image, result.latest, dry_run, push))
            except EmptyIndex as err:
                applied.append(Result(result.image, "skipped", result.latest, str(err)))
            except (ValueError, subprocess.CalledProcessError, OSError) as err:
                applied.append(Result(result.image, "error", result.latest, str(err)))
            finally:
                if push and base:
                    git("reset", "--hard", base)
        results = applied

    report(results)
    write_github_summary(results)

    if any(r.status == "error" for r in results):
        sys.exit(1)


if __name__ == "__main__":
    main()
