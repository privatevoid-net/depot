{ config, depot, lib, ... }:

let
  inherit (depot.lib.meta) domain;
in
{
  services.circus = {
    nodes.server = [ "thousandman" ];
    nodes.agent = [ "prophet" ];
    nixos.server = [ ./server.nix ];
    nixos.agent = [ ./agent.nix ];
    meshLinks.server.circusServer.link.protocol = "http";
    secrets = with config.services.circus.nodes; {
      cacheKey = {
        nodes = server;
      };
      webhookSecretsEncryptionKey = {
        nodes = server;
        generate = lib.const "base64 -w0 /dev/random | head -c128";
      };
      joinToken = {
        nodes = agent;
        generate = lib.const "base64 -w0 /dev/random | head -c128";
      };
    };
  };

  links = let
    host = builtins.head config.services.circus.nodes.server;
  in config.lib.forService "circus" {
    circusAgentRpc = {
      protocol = "circus+tls";
      ipv4 = depot.hours.${host}.interfaces.primary.addrPublic;
      hostname = "circus-agent-rpc.${domain}";
    };
  };

  ways = let
    host = builtins.head config.services.circus.nodes.server;
  in config.lib.forService "circus" {
    circus = {
      target = config.hostLinks.${host}.circusServer.url;
    };
  };

  dns.zones = config.lib.forService "circus" {
    ${domain}.records = {
      circus-agent-rpc.target = [
        config.links.circusAgentRpc.ipv4
      ];
    };
  };
}
