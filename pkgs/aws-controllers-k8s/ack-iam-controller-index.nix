{ lib, kubepkgs }:
kubepkgs.fetchOciImage {
  imageName = "public.ecr.aws/aws-controllers-k8s/iam-controller";
  lock = ./ack-iam-controller-index.json;

  meta = {
    description = "AWS Controllers for Kubernetes IAM controller container image mirror";
    homepage = "https://aws-controllers-k8s.github.io/community/";
    license = lib.licenses.asl20;
  };
}
