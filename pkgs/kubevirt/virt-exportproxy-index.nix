{ lib, kubepkgs }:
kubepkgs.fetchOciImage {
  imageName = "quay.io/kubevirt/virt-exportproxy";
  lock = ./virt-exportproxy-index.json;

  meta = {
    description = "KubeVirt virt-exportproxy container image mirror";
    homepage = "https://github.com/kubevirt/kubevirt";
    license = lib.licenses.asl20;
  };
}
