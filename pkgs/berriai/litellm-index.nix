{ lib, kubepkgs }:
kubepkgs.fetchOciImage {
  imageName = "ghcr.io/berriai/litellm";
  lock = ./litellm-index.json;
  # Each release is tagged both with and without the v prefix; follow one.
  tagPattern = "v[0-9]+\\.[0-9]+\\.[0-9]+";

  meta = {
    description = "LiteLLM container image mirror";
    homepage = "https://www.litellm.ai";
    license = lib.licenses.mit;
  };
}
