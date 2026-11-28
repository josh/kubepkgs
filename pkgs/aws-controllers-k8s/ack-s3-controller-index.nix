{ lib, kubepkgs }:
kubepkgs.fetchOciImage {
  imageName = "public.ecr.aws/aws-controllers-k8s/s3-controller";
  lock = ./ack-s3-controller-index.json;

  meta = {
    description = "AWS Controllers for Kubernetes S3 controller container image mirror";
    homepage = "https://aws-controllers-k8s.github.io/community/";
    license = lib.licenses.asl20;
  };
}
