{ config, depot, ... }:

{
  services.manic-systems-circus = {
    nodes.server = config.services.manic-systems-infrastructure.nodes.host;
    nixos.server = [ ./server.nix ];
    secrets = with config.services.manic-systems-circus.nodes; {
      s3Credentials = {
        nodes = server;
      };
      cacheKey = {
        nodes = server;
      };
      s3CacheKey = {
        nodes = server;
      };
      webhookSecretsEncryptionKey = {
        nodes = server;
      };
    };
  };

  ways = config.lib.forService "manic-systems-circus" {
    ci = {
      target = "http://10.2.100.1:30001";
      domainSuffix = "manic.systems";
    };
  };

  dns.zones = config.lib.forService "manic-systems-circus" {
    "manic.systems".records = {
      circus-agent-rpc.target = map
        (node: depot.hours.${node}.interfaces.primary.addrPublic)
        config.services.manic-systems-circus.nodes.server;
    };
  };
}
