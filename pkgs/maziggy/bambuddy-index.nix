{ lib, kubepkgs }:
kubepkgs.fetchOciImage {
  imageName = "ghcr.io/maziggy/bambuddy";
  lock = ./bambuddy-index.json;

  meta = {
    description = "Bambuddy container image mirror";
    homepage = "https://bambuddy.cool";
    license = lib.licenses.agpl3Only;
  };
}
