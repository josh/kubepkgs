{ lib, kubepkgs }:
kubepkgs.fetchOciImage {
  imageName = "quay.io/kubevirt/virt-template-apiserver";
  lock = ./virt-template-apiserver-index.json;
  # KubeVirt 1.10 bundles virt-template 0.3; a newer minor arrives with a
  # KubeVirt bump, not on its own.
  tagPattern = "v0\\.3\\.[0-9]+";

  meta = {
    description = "KubeVirt virt-template-apiserver container image mirror";
    homepage = "https://github.com/kubevirt/virt-template";
    license = lib.licenses.asl20;
  };
}
