{ lib, kubepkgs }:
kubepkgs.fetchhelm {
  url = "https://prometheus-community.github.io/helm-charts";
  chart = "prometheus";
  version = "31.3.0";
  hash = "sha256-5GTQQWtQ4N1sbYDaWU1hTAlZ6+U7Oo6Rscx8vl7wSzs=";

  meta = {
    description = "Helm chart for Prometheus, a monitoring system and time series database";
    homepage = "https://prometheus.io";
    license = lib.licenses.asl20;
  };
}
