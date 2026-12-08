let
  defaultPlatforms = [
    "linux/amd64"
    "linux/arm64"
  ];
in
{
  lib,
  stdenvNoCC,
  cacert,
  crane,
  yq,
  src,
  pname,
  version,
  imagePlatforms ? defaultPlatforms,
}:
stdenvNoCC.mkDerivation {
  inherit pname version;
  name = "${src.name}-images";

  __structuredAttrs = true;

  inherit src;
  platforms = imagePlatforms;
  omittedPlatforms = lib.subtractLists imagePlatforms defaultPlatforms;

  outputHashAlgo = "sha256";
  outputHashMode = "flat";
  outputHash = builtins.hashString "sha256" "${pname} ${version} ok\n";
  impureEnvVars = lib.fetchers.proxyImpureEnvVars;

  nativeBuildInputs = [
    crane
    cacert
    yq
  ];

  buildCommand = ''
    # Index children are trusted by their platform entries, as runtimes select them; some
    # upstreams mislabel the children's configs. A bare manifest names no platform, so its
    # config is what says.
    platformsOf() {
      local manifest
      manifest=$(crane manifest "$1")
      if yq -e 'has("manifests")' <<<"$manifest" >/dev/null; then
        yq -r '.manifests[].platform | select(.) | "\(.os)/\(.architecture)"' <<<"$manifest"
      else
        crane config "$1" | yq -r '"\(.os)/\(.architecture)"'
      fi
    }

    imagesRaw=$(find "$src" \( -name '*.yaml' -o -name '*.yml' -o -name '*.tpl' \) -exec yq -r '.. | .image? // empty | strings' {} + | sort -u)
    if [ -z "$imagesRaw" ]; then
      echo "no images found in $src" >&2
      exit 1
    fi
    readarray -t images <<<"$imagesRaw"
    declare -A provided
    for image in "''${images[@]}"; do
      provided[$image]=$(platformsOf "$image")
      for platform in "''${platforms[@]}"; do
        if ! grep -qxF "$platform" <<<"''${provided[$image]}"; then
          echo "$image has no $platform image" >&2
          exit 1
        fi
      done
    done

    # Narrowing is a workaround, so fail once upstream ships what it left out.
    for platform in "''${omittedPlatforms[@]}"; do
      for image in "''${images[@]}"; do
        grep -qxF "$platform" <<<"''${provided[$image]}" || continue 2
      done
      echo "every image now has $platform, so imagePlatforms no longer needs to leave it out" >&2
      exit 1
    done

    printf '%s %s ok\n' "$pname" "$version" >"$out"
  '';
}
