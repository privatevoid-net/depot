{ cluster, config, lib, ... }:

let
  inherit (cluster.config.services.manic-systems-circus) secrets;
  mountSecret = name: source: "${source}:/run/host/credentials/circus.${name}:rootidmap";
in

{
  security.acme.certs."circus-agent-rpc.manic.systems" = {
    dnsProvider = "exec";
  };

  systemd.nspawn.lionsmith.settings.Files = {
    BindReadOnly = (
      lib.mapAttrsToList (name: value: mountSecret name value.path) secrets
    ) ++ [
      (mountSecret "rpc.tlsCertificate" "${config.security.acme.certs."circus-agent-rpc.manic.systems".directory}/fullchain.pem")
      (mountSecret "rpc.tlsKey" "${config.security.acme.certs."circus-agent-rpc.manic.systems".directory}/key.pem")
    ];
  };

  networking.nat.forwardPorts = [
    {
      sourcePort = 8443;
      destination = "10.2.100.1:8443";
      proto = "tcp";
    }
  ];
}
