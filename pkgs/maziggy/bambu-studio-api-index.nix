{ lib, kubepkgs }:
kubepkgs.fetchOciImage {
  imageName = "ghcr.io/maziggy/bambu-studio-api";
  lock = ./bambu-studio-api-index.json;
  # Tagged by the Bambuddy release it ships with, not by slicer version.
  tagPrefix = "bambuddy-";

  meta = {
    description = "Bambu Studio slicer API container image mirror";
    homepage = "https://github.com/maziggy/orca-slicer-api";
    license = lib.licenses.agpl3Only;
  };
}
