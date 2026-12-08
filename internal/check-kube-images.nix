{
  lib,
  stdenvNoCC,
  cacert,
  crane,
  yq,
  src,
  pname,
  version,
  imagePlatforms ? [
    "linux/amd64"
    "linux/arm64"
  ],
}:
stdenvNoCC.mkDerivation {
  inherit pname version;
  name = "${src.name}-images";

  __structuredAttrs = true;

  inherit src;
  platforms = imagePlatforms;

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
    imagesRaw=$(find "$src" \( -name '*.yaml' -o -name '*.yml' -o -name '*.tpl' \) -exec yq -r '.. | .image? // empty | strings' {} + | sort -u)
    if [ -z "$imagesRaw" ]; then
      echo "no images found in $src" >&2
      exit 1
    fi
    readarray -t images <<<"$imagesRaw"
    for image in "''${images[@]}"; do
      manifest=$(crane manifest "$image")
      if yq -e 'has("manifests")' <<<"$manifest" >/dev/null; then
        for platform in "''${platforms[@]}"; do
          crane manifest --platform "$platform" "$image" >/dev/null
        done
        continue
      fi
      # --platform accepts a bare manifest for any platform, so read what its config says.
      # Index children are left alone: some upstreams mislabel their configs, and runtimes
      # select by the index's platform.
      actual=$(crane config "$image" | yq -r '"\(.os)/\(.architecture)"')
      for platform in "''${platforms[@]}"; do
        if [ "$actual" != "$platform" ]; then
          echo "$image: wanted $platform, got $actual" >&2
          exit 1
        fi
      done
    done
    printf '%s %s ok\n' "$pname" "$version" >"$out"
  '';
}
