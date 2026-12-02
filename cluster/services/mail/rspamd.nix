{ cluster, config, depot, pkgs, ... }:
let
  inherit (depot.lib.meta) domain;
  inherit (cluster.config.services.mail) secrets;
in
{
  links.redis-rspamd.useRandomAddr = true;

  services.rspamd = {
    enable = true;
    postfix.enable = true;
    locals = {
      "dkim_signing.conf".text = ''
        enabled = true;

        domain {
          ${domain} {
            selector = "${domain}";
            path = "${secrets.dkimKey.path}";
          }
        }

        sign_authenticated = true;
        sign_local = true;
        sign_inbound = false;

        use_esld = true;
        check_pubkey = true;
        allow_username_mismatch = true;
        auth_only = true;
      '';
      "redis.conf".text = ''
        servers = "${config.links.redis-rspamd.tuple}";
      '';
    };
  };

  services.redis = {
    package = pkgs.valkey;
    servers.rspamd = {
      enable = true;
      bind = config.links.redis-rspamd.ipv4;
      inherit (config.links.redis-rspamd) port;
    };
  };
}
