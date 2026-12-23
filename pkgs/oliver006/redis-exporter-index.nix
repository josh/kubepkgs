{ lib, kubepkgs }:
kubepkgs.fetchOciImage {
  imageName = "ghcr.io/oliver006/redis_exporter";
  lock = ./redis-exporter-index.json;

  meta = {
    description = "Prometheus exporter for Redis and Valkey container image mirror";
    homepage = "https://github.com/oliver006/redis_exporter";
    license = lib.licenses.mit;
  };
}
