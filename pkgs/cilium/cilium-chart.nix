{ lib, kubepkgs }:
kubepkgs.fetchhelm {
  url = "https://helm.cilium.io/";
  chart = "cilium";
  version = "1.20.6";
  hash = "sha256-ZWLY1U7HEFKuehY6Gv8pfehaN0ZPhBX8Rqe+kCwfxKo=";

  meta = {
    description = "Helm chart for Cilium, eBPF-based networking, observability, and security";
    homepage = "https://cilium.io";
    license = lib.licenses.asl20;
  };
}
