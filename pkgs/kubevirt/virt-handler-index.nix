{ lib, kubepkgs }:
kubepkgs.fetchOciImage {
  imageName = "quay.io/kubevirt/virt-handler";
  lock = ./virt-handler-index.json;

  meta = {
    description = "KubeVirt virt-handler container image mirror";
    homepage = "https://github.com/kubevirt/kubevirt";
    license = lib.licenses.asl20;
  };
}
