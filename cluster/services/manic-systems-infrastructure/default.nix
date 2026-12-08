{ config, depot, ... }:

{
  services.manic-systems-infrastructure = {
    nodes.host = [ "thousandman" ];
    nixos.host = ./host.nix;
    meshLinks.host.warpgate.link.protocol = "https";
  };

  ways = let
    host = builtins.head config.services.circus.nodes.server;
  in config.lib.forService "manic-systems-infrastructure" {
    warpgate-manic-systems = {
      target = config.hostLinks.${host}.warpgate.url;
      name = "warpgate";
      domainSuffix = "manic.systems";
      extras = {
        locations."/".proxyWebsockets = true;
        extraConfig = ''
          proxy_ssl_verify off;
        '';
      };
    };
  };

  dns.zones = config.lib.forService "manic-systems-infrastructure" {
    "manic.systems".records = {
      connect.target = map
        (node: depot.hours.${node}.interfaces.primary.addrPublic)
        config.services.manic-systems-infrastructure.nodes.host;
    };
  };
}
