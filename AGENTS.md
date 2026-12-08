# Agents Guide

## Setup

If `nix` is not installed, use the Determinate Systems installer:

```sh
$ curl --proto '=https' --tlsv1.2 -sSf -L https://install.determinate.systems/nix | sh -s -- install --no-confirm
$ . /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
```

Ensure flake inputs are downloaded before running in an offline sandbox:

```sh
$ nix flake archive
$ nix flake archive ./internal/
```

## Testing

```sh
$ nix flake check --show-trace --print-build-logs --keep-going
```

These flags will give you the most verbose output for debugging. When running in an offline sandox, you should append `--offline`.

## Formatting

`nix flake check` will also check if source files are formatted correctly. If there is a formatting issue, run `nix fmt` to fix it.

## Ordering

`nixfmt` does not reorder anything, so these are maintained by hand. They follow the de-facto convention in `NixOS/nixpkgs`, which is role-based rather than alphabetical.

### Package arguments

Order the `callPackage` argument set by role, and alphabetize only within the dependency group:

1. `lib`
2. Builder — `stdenvNoCC`, `buildGo127Module`
3. Source — `fetchFromGitHub`, and `kubepkgs` (it supplies a chart as `src`, plus `fetchhelm`, `renderHelmTemplate`, and `checkKubeImages`)
4. Dependencies, alphabetized — `jq`, `yq`. Packages a test consumes belong here, not in the group below
5. Passthru machinery — `nix-update-script`, `runCommand`

```nix
{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  jq,
  nix-update-script,
  runCommand,
}:
```

Every argument list here is flat — no package reaches eight arguments. If one ever does, separate the groups with blank lines. Add `#` comments only when the groups are not self-evident.

### Derivation attributes

Order attributes by the build lifecycle:

`pname` → `version` → format flags (`__structuredAttrs`, `outputs`) → `src` → `vendorHash` → `nativeBuildInputs` → phases in lifecycle order (`buildCommand`, or `buildPhase` then `installPhase`) → `passthru` → `meta`

`pname` is always first and `meta` is always last, with `passthru` immediately before it.

### Wrapper call sites

Most packages wrap an `internal/` builder and pass an attribute set instead of building a derivation themselves. Only the handful that fetch upstream YAML directly, or copy files out of a chart, call `mkDerivation` and follow the attribute order above.

A `*-chart.nix` wrapping `kubepkgs.fetchhelm`: `pname` (only when it differs from the default `<chart>-chart`) → `url` → `chart` → `version` → `hash` → `ignoredVersions` → `crds` → `helmTestValues`/`helmTestArgs` → `imagePlatforms` → `meta`.

`crds` opts the chart into a committed CRD module: `file` is the generated module under the top-level `crds/`, and `values` is whatever its render needs. Generated modules never live under `pkgs/`, because every `pkgs/*/*.nix` is `callPackage`d and a module is not a derivation. `crds/` is excluded from `treefmt` because the generator emits parens `statix` would strip.

`crds.attrNameOverrides` maps a CRD name to the module's option name, for kinds whose generated name would collide with another module (ACK's IAM `Role` against Kubernetes `roles`). `crds.exclude` lists CRD names to leave out of the module, for CRDs that several charts ship and only one module may declare (ACK's shared `services.k8s.aws` kinds).

Modules are always rendered against `kubernetes.version` from this repo's own nixpkgs, so the Kubernetes version is owned here rather than inherited from whichever nixpkgs the generator happens to pin. It moves only when nixpkgs does, and the drift check shows what changed.

Setting `crds` adds a `tests.crds` drift check, so `nix flake check` fails when the committed module no longer matches the chart. `nix run .#update-crd-modules -- --write` regenerates it, and `update-helm-charts` does the same in the same commit as a version bump.

A package whose CRDs come from upstream source rather than a chart opts in the same way by hand: `passthru.crds`, `passthru.crdModule`, `passthru.crdModuleGenerated` from `kubepkgs.buildCrdModule.fromCRD`, and `tests.crds` from `kubepkgs.checkCrdModule`. `talos-manifests` is the example. The `update-script` sweep regenerates its module and amends it into the version bump commit.

`ignoredVersions` holds exact upstream versions that `update-helm-charts` must never select, for releases that are published but broken. Always comment why, and delete the entry once upstream is fixed — it is a pin against a known-bad release, not a permanent ceiling.

`imagePlatforms` narrows the platforms `tests.images` requires of every image the chart renders, which default to `linux/amd64` and `linux/arm64`. Reach for it only when upstream publishes no arm64 image at all (Harbor's 2.15 images are amd64 only), and always comment why. The check fails once every image ships a platform it leaves out, so the override is deleted in the bump that makes it unnecessary rather than outliving its reason. An image published as a bare single-platform manifest is checked by the `os`/`architecture` in its config, because `crane --platform` accepts one for any platform it is asked about. An index is trusted by its platform entries, since some upstreams (descheduler, ACK) label their arm64 children's configs `amd64`.

A `*-manifests.nix` wrapping `kubepkgs.renderHelmTemplate`: `pname` → `src` (the chart) → `chartName` → `helmArgs`/`helmValues` when the render needs them → `meta`. The helper supplies `version` from `src`, a `parse` test, and `meta.platforms`, so none of those are repeated at the call site.

### Mirrored images

A `*-index.nix` wrapping `kubepkgs.fetchOciImage`: `imageName` → `lock` → `tagPattern` → `tagPrefix` → `meta`. The same-named `.json` lock is generated by `nix run .#update-oci-images -- --init <imageName>:<tag>@<digest> --lock <path>`. Never edit it by hand.

`tagPattern` is an optional regex, matched against the whole tag, that limits which published tags `update-oci-images` considers. Reach for it when an upstream mixes channels in one repository with tags that still parse as semver — Jellyfin tags nightlies with bare dates like `2026101212`, which would otherwise win over the `12.2` release. Always comment why. Evaluation throws when the pinned tag does not match it, so a pattern can never silently freeze updates.

`tagPrefix` is an optional literal string for upstreams whose versioned tags carry a fixed prefix that does not parse as semver, such as Gitea's runner images tagging `ubuntu-24.04-v26.11.03`. `update-oci-images` considers only tags that start with it and compares what follows, so `ubuntu-24.04-v26.11.04` wins while `ubuntu-24.04-slim-v26.11.04` and `ubuntu-26.04-v26.11.04` are never candidates. Evaluation throws when the pinned tag does not start with it, as it does for `tagPattern`.

The mirror holds only `linux/amd64` and `linux/arm64`, plus the attestations that describe them — the same platforms `check-kube-images` verifies. So the lock's `index` is upstream's index with the other platforms filtered out, and its `digest` is that trimmed index's digest, not upstream's. `upstreamDigest` records where it came from. Child manifests and layers are byte-identical to upstream.

`builtins.toJSON` is canonical (sorted keys, no whitespace), and the updater hashes the same serialization. That means `passthru.imageDigest` is known at evaluation time without importing from derivation. Evaluation throws when the lock's `digest` disagrees with its `index`. Cluster manifests that pin an image by digest pin `imageDigest`, which a push with `--preserve-digests` reproduces.

Some upstreams publish a bare single-platform manifest instead of an index (Harbor's images were `linux/amd64` only through 2.15.4). Its lock carries a `manifest` descriptor (`mediaType`, `size`, `platform`) in place of `index`, and the manifest itself is mirrored byte for byte, so `digest` equals `upstreamDigest` and the manifest's fixed-output fetch is what verifies it. The updater rejects a bare manifest for any platform outside the two above.

### JSON snapshots

A `pkgs/*/*.nix` paired with a same-named `.json` vendors a JSON payload fetched from an upstream HTTP endpoint. The `.json` is that payload re-serialized as 2-space JSON rather than the bytes off the wire — endpoints serve minified or pretty bytes unpredictably, so the wire bytes churn even when nothing changed. The derivation's single output is that file, so `nix build` then `cat result` reproduces it.

Every `pkgs/*/*.json` is generated, so `treefmt` excludes them all, the same way it excludes `crds/*.nix`. The updater's serializer owns their formatting and `prettier` disagrees with it on short arrays — it collapses a two-element list onto one line — so a formatted snapshot and a freshly fetched one would differ forever, each tool undoing the other. This applies equally to the OCI index lockfiles, which the same serializer writes.

`passthru.data` is the same payload parsed with `builtins.fromJSON`, so consumers read it at evaluation time instead of importing from derivation. `passthru.jsonSnapshot` is the refresh marker — `url`, plus the `file` and `snapshot` paths — and must stay small, because `update-json-snapshots` reads it with `nix eval --json`. Keep the payload out of it.

An optional `filter` in the marker is a jq program applied at scrape time, so the snapshot is a projection of its endpoint rather than the whole of it. Reach for it when an endpoint is far larger than the slice this repo needs: `aws-ip-ranges-s3` keeps only `service == "S3"`, which is 6.8k lines instead of 105k, and a file that size would otherwise be rewritten most days and make its own update PRs unreadable. Filter by the dimension a consumer would never vary — service, not region — and add a test asserting the filter held, so an upstream rename fails here rather than silently emptying a downstream egress rule.

`nix run .#update-json-snapshots -- --dry-run` previews a refresh and `--write` applies one without committing. These packages carry no `passthru.updateScript`: the `json-snapshots` workflow job refreshes them, not the `update-script` sweep. A `tests.data` check asserts `passthru.data` still equals the built file, so the evaluation and build paths cannot drift.

### Exceptions

`internal/*.nix` mix nixpkgs dependencies with caller-supplied derivation parameters (`src`, `pname`, `chartName`, `helmValues`). Keep nixpkgs dependencies first, then the parameters, then the `?`-defaulted ones; do not interleave them.
