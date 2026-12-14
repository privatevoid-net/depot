{ cluster, config, depot, depot', ... }:

let
  inherit (depot.lib.meta) domain;
  inherit (cluster.config.services.circus) secrets;
  link = cluster.config.hostLinks.${config.networking.hostName}.circusServer;
  rpcLink = cluster.config.links.circusAgentRpc;
in

{
  imports = [
    depot.inputs.circus.nixosModules.default
    ./projects.nix
  ];

  security.acme.certs."circus-agent-rpc.${domain}" = {
    dnsProvider = "exec";
    group = "circus";
    reloadServices = [
      "circus-queue-runner.service"
    ];
  };

  services.circus = {
    enable = true;
    package = depot'.inputs.circus.packages.circus-server;
    evaluatorPackage = depot'.inputs.circus.packages.circus-evaluator;
    queueRunnerPackage = depot'.inputs.circus.packages.circus-queue-runner;
    migratePackage = depot'.inputs.circus.packages.circus-cli;
    server.enable = true;
    evaluator.enable = true;
    queueRunner.enable = true;
    settings = {
      ui = {
        brand_name = "Private Void CI";
        brand_subtitle = "Powered by Circus";
      };
      server = {
        host = link.ipv4;
        inherit (link) port;
        webhook_secret_encryption_key_file = secrets.webhookSecretsEncryptionKey.path;
      };
      database.url = "postgresql:///circus?host=/run/postgresql&user=circus";
      evaluator = {
        poll_interval = 600;
        max_concurrent_evals = 2;
        eval_workers = 2;
        memory_limit_mb = 2048;
      };
      cache = {
        cache_url = "https://cache.${domain}";
      };
      signing = {
        enabled = true;
        public_key = "cache.privatevoid.net:SErQ8bvNWANeAvtsOESUwVYr2VJynfuc9JRwlzTTkVg=";
        key_file = secrets.cacheKey.path;
      };
      queue_runner = {
        poll_interval = 30;
        build_timeout = 10800;
        workers = 0;
        rpc = {
          bind = "${rpcLink.ipv4}:${rpcLink.portStr}";
          join_tokens = [
            { name = "agents"; token_hash = "83bf5173d09ec0f9d557e43a291a82e5c46fb131ede96f5dc93752ccbb0c17a2"; }
          ];
          max_connections = 32;
          heartbeat_ttl_secs = 120;
          tls = {
            cert_file = "${config.security.acme.certs."circus-agent-rpc.${domain}".directory}/fullchain.pem";
            key_file = "${config.security.acme.certs."circus-agent-rpc.${domain}".directory}/key.pem";
          };
          cache_substituter = "https://circus.${domain}/nix-cache";
          cache_public_key = "cache.privatevoid.net:SErQ8bvNWANeAvtsOESUwVYr2VJynfuc9JRwlzTTkVg=";
        };
      };
    };
  };

  systemd.services = {
    circus-evaluator.serviceConfig.Slice = "builder.slice";
  };

  networking.firewall.allowedTCPPorts = [
    rpcLink.port
  ];
}
