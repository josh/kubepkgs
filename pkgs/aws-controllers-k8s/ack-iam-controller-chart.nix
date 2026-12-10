{ lib, kubepkgs }:
kubepkgs.fetchhelm {
  pname = "ack-iam-controller-chart";
  url = "oci://public.ecr.aws/aws-controllers-k8s/iam-chart";
  chart = "iam-chart";
  version = "1.13.1";
  hash = "sha256-CUdvuZKk1XrwKZCNZ9jeAmyekMXyfHIRyI1YEnKK5pw=";

  crds = {
    file = ../../crds/ack-iam-controller.nix;
    # Every ACK chart ships the shared services.k8s.aws CRDs; the S3 module declares them.
    exclude = [
      "fieldexports.services.k8s.aws"
      "iamroleselectors.services.k8s.aws"
    ];
    attrNameOverrides = {
      "groups.iam.services.k8s.aws" = "iamGroups";
      "instanceprofiles.iam.services.k8s.aws" = "iamInstanceProfiles";
      "openidconnectproviders.iam.services.k8s.aws" = "iamOpenIDConnectProviders";
      "policies.iam.services.k8s.aws" = "iamPolicies";
      "roles.iam.services.k8s.aws" = "iamRoles";
      "servicelinkedroles.iam.services.k8s.aws" = "iamServiceLinkedRoles";
      "users.iam.services.k8s.aws" = "iamUsers";
    };
  };

  meta = {
    description = "Helm chart for the AWS Controllers for Kubernetes IAM controller";
    homepage = "https://aws-controllers-k8s.github.io/community/";
    license = lib.licenses.asl20;
  };
}
