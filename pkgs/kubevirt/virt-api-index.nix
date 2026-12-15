{ lib, kubepkgs }:
kubepkgs.fetchOciImage {
  imageName = "quay.io/kubevirt/virt-api";
  lock = ./virt-api-index.json;

  meta = {
    description = "KubeVirt virt-api container image mirror";
    homepage = "https://github.com/kubevirt/kubevirt";
    license = lib.licenses.asl20;
  };
}
