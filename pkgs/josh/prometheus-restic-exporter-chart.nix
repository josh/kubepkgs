{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  kubepkgs,
  nix-update-script,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "prometheus-restic-exporter-chart";
  version = "2.1.1";

  src = fetchFromGitHub {
    owner = "josh";
    repo = "restic-exporter";
    tag = "v${finalAttrs.version}";
    hash = "sha256-j0Z8q8+yjKfwyXwS1K8/MMbkZdm17Vq8y9dbJTF6/9I=";
  };

  buildCommand = ''
    mkdir $out
    cp -R $src/charts/restic-exporter/. $out/
  '';

  passthru.updateScript = nix-update-script { extraArgs = [ "--version=stable" ]; };

  passthru.tests = {
    render = kubepkgs.renderHelmTemplate {
      src = finalAttrs.finalPackage;
      chartName = "restic-exporter";
      helmValues = {
        restic.repository = "s3:https://s3.example.com/restic";
      };
    };
  };

  meta = {
    description = "Helm chart for the Prometheus Restic exporter";
    homepage = "https://github.com/josh/restic-exporter/tree/main/charts/restic-exporter";
    license = lib.licenses.mit;
    platforms = lib.platforms.all;
  };
})
