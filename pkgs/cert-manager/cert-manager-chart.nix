{ lib, kubepkgs }:
kubepkgs.fetchhelm {
  url = "oci://quay.io/jetstack/charts/cert-manager";
  chart = "cert-manager";
  version = "1.22.0";
  hash = "sha256-wYVQXFLx1hxiNo70Q5FojZ4TEjRYM54swDegXXjJ0f0=";

  crds = {
    file = ../../crds/cert-manager.nix;
    values.crds.enabled = true;
  };

  meta = {
    description = "Helm chart for cert-manager, automating TLS certificate management on Kubernetes";
    homepage = "https://cert-manager.io";
    license = lib.licenses.asl20;
  };
}
