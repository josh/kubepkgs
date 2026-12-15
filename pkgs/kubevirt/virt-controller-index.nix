{ lib, kubepkgs }:
kubepkgs.fetchOciImage {
  imageName = "quay.io/kubevirt/virt-controller";
  lock = ./virt-controller-index.json;

  meta = {
    description = "KubeVirt virt-controller container image mirror";
    homepage = "https://github.com/kubevirt/kubevirt";
    license = lib.licenses.asl20;
  };
}
