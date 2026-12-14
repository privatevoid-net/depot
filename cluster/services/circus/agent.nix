{ cluster, config, depot, depot', lib, ... }:

let
  inherit (cluster.config.services.circus) secrets;
in

{
  imports = [
    depot.inputs.circus.nixosModules.circus-agent
  ];

  services.circus-agent = {
    enable = true;
    package = depot'.inputs.circus.packages.circus-agent;
    joinTokenFile = secrets.joinToken.path;
    settings.agent = {
      name = config.networking.hostName;
      runner_url = cluster.config.links.circusAgentRpc.url;
      supported_features = config.nix.settings.system-features;
      max_jobs = lib.pipe config.reflection.hardware.cpu.cores [
        (lib.flip builtins.div 2)
        builtins.floor
        (lib.max 2)
      ];
      inherit (config.nix.settings) cores;
      heartbeat_interval_secs = 30;
      reconnect_delay_secs = 10;
    };
  };
}
