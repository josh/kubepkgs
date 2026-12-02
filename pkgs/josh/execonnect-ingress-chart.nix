{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  kubepkgs,
  nix-update-script,
  runCommand,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "execonnect-ingress-chart";
  version = "0.1.0";

  src = fetchFromGitHub {
    owner = "josh";
    repo = "execonnect-ingress";
    tag = "v${finalAttrs.version}";
    hash = "sha256-yM7j9pwFdaXXXbZVkaO5QENlnsZbyN9g2y3TsgwZjVs=";
  };

  buildCommand = ''
    mkdir $out
    cp -R $src/charts/execonnect-ingress/. $out/
  '';

  passthru.updateScript = nix-update-script { extraArgs = [ "--version=stable" ]; };

  passthru.tests = {
    files =
      runCommand "test-execonnect-ingress-chart-files"
        {
          __structuredAttrs = true;
        }
        ''
          diff -r ${finalAttrs.src}/charts/execonnect-ingress ${finalAttrs.finalPackage}
          touch $out
        '';

    render = kubepkgs.renderHelmTemplate {
      src = finalAttrs.finalPackage;
      chartName = "execonnect-ingress";
      helmValues = {
        daemon.image.repository = "registry.example.com/execonnect";
      };
    };
  };

  meta = {
    description = "Helm chart for the exe.dev execonnect Ingress controller";
    homepage = "https://github.com/josh/execonnect-ingress/tree/main/charts/execonnect-ingress";
    license = lib.licenses.mit;
    platforms = lib.platforms.all;
  };
})
