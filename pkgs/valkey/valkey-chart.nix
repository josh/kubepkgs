{ lib, kubepkgs }:
kubepkgs.fetchhelm {
  url = "https://valkey.io/valkey-helm";
  chart = "valkey";
  version = "1.1.1";
  hash = "sha256-8AJbYD69WUC/Ypg6NzAD8wOCEBZGxAePHoT3R120DgU=";

  meta = {
    description = "Helm chart for Valkey, a high-performance key/value datastore";
    homepage = "https://github.com/valkey-io/valkey-helm";
    license = lib.licenses.bsd3;
  };
}
