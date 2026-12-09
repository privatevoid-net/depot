{ config, depot, lib, pkgs, ... }:

{
  links.heisenbridge.protocol = "http";

  services.heisenbridge = {
    enable = true;
    address = config.links.heisenbridge.ipv4;
    inherit (config.links.heisenbridge) port;
    homeserver = "http://localhost:8008";
    owner = "@max:${config.services.matrix-synapse.settings.server_name}";
  };

  services.matrix-synapse.settings = {
    app_service_config_files = [
      "/var/lib/heisenbridge/registration.yml"
    ];
  };

  systemd.services.heisenbridge.preStart = lib.mkAfter ''
    ${pkgs.yq}/bin/yq '.heisenbridge.media_url = "https://irc.bridges.matrix.${depot.lib.meta.domain}"' \
      /var/lib/heisenbridge/registration.yml \
      > /var/lib/heisenbridge/registration.yml.new
    chown --reference=/var/lib/heisenbridge/registration.yml /var/lib/heisenbridge/registration.yml.new
    chmod --reference=/var/lib/heisenbridge/registration.yml /var/lib/heisenbridge/registration.yml.new
    mv /var/lib/heisenbridge/registration.yml.new /var/lib/heisenbridge/registration.yml
  '';

  services.nginx.virtualHosts."irc.bridges.matrix.${depot.lib.meta.domain}" = depot.lib.nginx.vhosts.basic // {
    locations."/_heisenbridge/media/".proxyPass = config.links.heisenbridge.url;
  };
}
