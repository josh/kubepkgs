{ lib, kubepkgs }:
kubepkgs.fetchhelm {
  url = "oci://ghcr.io/usekaneo/charts/kaneo";
  chart = "kaneo";
  version = "2.52.0";
  hash = "sha256-x553DO0ylxI3ju2p+dPorSoWJChz1i1VT9pjkiRn/Us=";

  helmTestValues = {
    kaneo.env = {
      clientUrl = "https://kaneo.example.com";
      existingSecret = {
        enabled = true;
        name = "kaneo-auth";
      };
    };
  };

  meta = {
    description = "Helm chart for Kaneo, self-hosted project management";
    homepage = "https://kaneo.app";
    license = lib.licenses.mit;
  };
}
