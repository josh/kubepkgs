{ lib, kubepkgs }:
kubepkgs.fetchOciImage {
  imageName = "quay.io/kubevirt/virt-operator";
  lock = ./virt-operator-index.json;

  meta = {
    description = "KubeVirt virt-operator container image mirror";
    homepage = "https://github.com/kubevirt/kubevirt";
    license = lib.licenses.asl20;
  };
}
