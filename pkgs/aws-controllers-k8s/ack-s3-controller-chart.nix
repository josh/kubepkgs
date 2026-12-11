{ lib, kubepkgs }:
kubepkgs.fetchhelm {
  pname = "ack-s3-controller-chart";
  url = "oci://public.ecr.aws/aws-controllers-k8s/s3-chart";
  chart = "s3-chart";
  version = "1.17.0";
  hash = "sha256-9GkLuTDirC+zPGS23BEj+9SIRk2SSonblkW+/ACi+1E=";

  crds = {
    file = ../../crds/ack-s3-controller.nix;
    attrNameOverrides."buckets.s3.services.k8s.aws" = "s3Buckets";
  };

  meta = {
    description = "Helm chart for the AWS Controllers for Kubernetes S3 controller";
    homepage = "https://aws-controllers-k8s.github.io/community/";
    license = lib.licenses.asl20;
  };
}
