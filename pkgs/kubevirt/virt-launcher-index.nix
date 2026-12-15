{ lib, kubepkgs }:
kubepkgs.fetchOciImage {
  imageName = "quay.io/kubevirt/virt-launcher";
  lock = ./virt-launcher-index.json;

  meta = {
    description = "KubeVirt virt-launcher container image mirror";
    homepage = "https://github.com/kubevirt/kubevirt";
    license = lib.licenses.asl20;
  };
}
