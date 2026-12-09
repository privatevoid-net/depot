{ config, lib, ... }:

let
  cfg = config.services.nginx.protection;

  dropConfig = {
    extraConfig = ''
      return 444;
    '';
  };
in

{
  options.services.nginx = {
    protection = {
      locations = lib.mkOption {
        type = lib.types.listOf lib.types.str;
      };
    };
    virtualHosts = lib.mkOption {
      type = lib.types.attrsOf (lib.types.submodule ({ config, ... }: {
        options.protection = {
          enable = lib.mkEnableOption "Protection" // { default = true; };
          locations = lib.mkOption {
            type = lib.types.listOf lib.types.str;
          };
        };
        config = {
          locations = lib.mkIf config.protection.enable (lib.genAttrs config.protection.locations (lib.const dropConfig));
          protection = {
            inherit (cfg) locations;
          };
        };
      }));
    };
  };

  config.services.nginx = {
    protection.locations = [
      "~ ^/\\.env$"
      "~ ^/\\.env\\."
      "~ ^/\\.DS_Store"
      "~ ^/terraform\\.tfstate$"
      "~ ^/\\.bash_history$"
      "~ ^/\\.npmrc$"
      "~ ^/backup\\.sql$"
      "~ ^/backup\\.zip$"
      "~ ^/backup\\.tar\\.gz$"
      "~ ^/dump\\.sql$"
      "~ ^/llms\\.txt$"
      "~ ^/\\.svn/"
      "~ ^/\\.ssh/"
      # comedy gold
      "~ ^/cgi-bin/"
      "~ ^/wp-admin/"
      "~ ^/+[A-Za-z0-9_-]*\\.php"
      # docker
      "~ ^/docker-compose"
      # cloud credentials
      "~ ^/\\.aws/"
      "~ ^/aws/credentials"
      # editor config directories
      "~ ^/\\.idea/"
      "~ ^/\\.vscode/"
      # .git, .github, .gitlab-ci.yml
      "~ ^/\\.git"
      # java shit
      "~ ^/actuator/"
      "~ ^/application\\.properties$"
      # random vendor shit
      "~ ^/api/sonicos/"
      "~ ^/sslvpnLogin\\.html$"
      # ms exchange
      "~ ^/ecp/Current/"
      "~ ^/owa/auth/"
      # no idea what this is but it can't be good
      "~ ^/zzcanary-"
    ];
  };
}
