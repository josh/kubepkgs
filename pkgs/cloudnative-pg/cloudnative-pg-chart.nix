{ lib, kubepkgs }:
kubepkgs.fetchhelm {
  url = "https://cloudnative-pg.github.io/charts";
  chart = "cloudnative-pg";
  version = "0.30.0";
  hash = "sha256-D9yTQtX2760EGI2pER91AaVtvy6GyUL1O1tF0fjoVsA=";

  crds.file = ../../crds/cloudnative-pg.nix;

  meta = {
    description = "Helm chart for the CloudNativePG PostgreSQL operator";
    homepage = "https://cloudnative-pg.io";
    license = lib.licenses.asl20;
  };
}
