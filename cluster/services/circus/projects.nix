{ lib, ... }:

let
  toList = lib.mapAttrsToList (name: value: value // { inherit name; });

  flakeProject = {
    url,
    description,
    expressions,
    systems ? null,
  }: {
    inherit description;
    repository_url = url;
    jobsets = lib.mapAttrsToList (name: nix_expression: {
      inherit name nix_expression;
    } // lib.optionalAttrs (systems != null) { inherit systems; }) expressions;
  };
in

{
  services.circus.settings.declarative.projects = toList {
    hyprspace = flakeProject {
      url = "https://github.com/hyprspace/hyprspace";
      description = "Lightweight VPN built on IPFS and libp2p";
      expressions = {
        checks = "checks";
        packages = "packages";
      };
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
    };
  };
}
