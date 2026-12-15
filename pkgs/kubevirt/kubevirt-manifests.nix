{
  lib,
  stdenvNoCC,
  fetchurl,
  kubepkgs,
  yq,
  nix-update-script,
  runCommand,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "kubevirt-manifests";
  version = "1.10.0";

  __structuredAttrs = true;

  src = fetchurl {
    url = "https://github.com/kubevirt/kubevirt/releases/download/v${finalAttrs.version}/kubevirt-operator.yaml";
    hash = "sha256-rTbr+KqyBsU44XRumsKVy3rEc0idwnuZpiJaF5Fem/I=";
  };

  buildCommand = ''
    mkdir $out
    cp $src $out/kubevirt-operator.yaml
  '';

  # The regex excludes upstream's alpha and rc tags
  passthru.updateScript = nix-update-script {
    extraArgs = [ "--version-regex=^v([0-9][0-9.]*)$" ];
  };

  # The operator manifest ships only the KubeVirt CRD; virt-operator applies
  # the VirtualMachine CRDs at runtime.
  passthru.crds = ../../crds/kubevirt.nix;

  passthru.crdModuleGenerated = kubepkgs.buildCrdModule.fromCRD {
    name = "kubevirt";
    crdFiles = [ "${finalAttrs.finalPackage}/kubevirt-operator.yaml" ];
  };

  passthru.crdModule = {
    inherit (finalAttrs) pname version;
    name = "kubevirt";
    file = builtins.toString finalAttrs.passthru.crds;
  };

  passthru.tests = {
    parse =
      runCommand "test-kubevirt-manifests-parse"
        {
          __structuredAttrs = true;
          nativeBuildInputs = [ yq ];
        }
        ''
          yq -r '.kind? // empty' ${finalAttrs.finalPackage}/kubevirt-operator.yaml >kinds.txt
          grep -qx CustomResourceDefinition kinds.txt
          grep -qx Deployment kinds.txt
          touch $out
        '';
    crds = kubepkgs.checkCrdModule {
      inherit (finalAttrs) pname;
      file = finalAttrs.passthru.crds;
      generated = finalAttrs.passthru.crdModuleGenerated;
    };
  };

  meta = {
    description = "KubeVirt operator manifests and KubeVirt CRD";
    homepage = "https://github.com/kubevirt/kubevirt";
    license = lib.licenses.asl20;
    platforms = lib.platforms.all;
  };
})
