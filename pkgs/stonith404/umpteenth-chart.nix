{ lib, kubepkgs }:
kubepkgs.fetchhelm {
  url = "oci://ghcr.io/stonith404/charts/umpteenth";
  chart = "umpteenth";
  version = "0.8.0";
  hash = "sha256-b5vLAdCeI6RlH9zwee6cym7j/H3usI2/ahfA1gI6hIc=";

  helmTestValues = {
    app.url = "https://umpteenth.example.com";
  };

  meta = {
    description = "Helm chart for Umpteenth, self-hosted agent jobs that run in sandboxes and turn into scripts";
    homepage = "https://umpteenth.dev";
    license = lib.licenses.agpl3Only;
  };
}
