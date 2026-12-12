{ lib, kubepkgs }:
kubepkgs.fetchhelm {
  url = "https://pkgs.tailscale.com/helmcharts";
  chart = "tailscale-operator";
  version = "1.106.5";
  hash = "sha256-JXJZzpMrFqlW/EwMihfBg9MkYMGMzPPpGyTd6RFpNYc=";

  crds.file = ../../crds/tailscale-operator.nix;

  meta = {
    description = "Helm chart for the Tailscale Kubernetes operator";
    homepage = "https://github.com/tailscale/tailscale";
    license = lib.licenses.bsd3;
  };
}
