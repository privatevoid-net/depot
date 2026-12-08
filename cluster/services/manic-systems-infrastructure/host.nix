{ cluster, config, depot, ... }:

let
  links = cluster.config.hostLinks.${config.networking.hostName};
  inherit (depot.hours.${config.networking.hostName}) interfaces;
in

{
  boot.kernel.sysctl."net.ipv4.ip_forward" = "1";

  networking.nat = {
    enable = true;
    externalInterface = interfaces.primary.link;
    internalIPs = [
      "10.2.100.0/24"
    ];
  };

  systemd.nspawn.lionsmith = {
    settings = {
      Exec = {
        Boot = true;
        RestrictAddressFamilies = [
          "AF_INET"
          "AF_INET6"
          "AF_UNIX"
          "AF_NETLINK"
          "AF_PACKET"
        ];
        Environment = [
          "CREDENTIALS_DIRECTORY=/run/host/credentials"
        ];
      };
      Network.Bridge = "vbridge";
    };
  };

  security.acme.certs."connect.manic.systems" = {
    dnsProvider = "exec";
    reloadServices = [
      "warpgate.service"
    ];
  };

  services.warpgate = {
    enable = true;
    settings = {
      database_url = "sqlite:/var/lib/warpgate/warpgate.db";
      external_host = "warpgate.manic.systems";
      http = {
        listen = links.warpgate.tuple;
        external_host = "warpgate.manic.systems";
        external_port = 443;
        trust_x_forwarded_headers = true;
      };
      ssh = {
        enable = true;
        listen = "${interfaces.primary.addr}:6767";
        external_host = "connect.manic.systems";
      };
      postgres = {
        enable = true;
        listen = "${interfaces.primary.addr}:5432";
        external_host = "connect.manic.systems";
        certificate = "/run/credentials/warpgate.service/warpgate.crt";
        key = "/run/credentials/warpgate.service/warpgate.key";
      };
    };
  };

  systemd.services.warpgate.serviceConfig = {
    LoadCredential = [
      "warpgate.crt:${config.security.acme.certs."connect.manic.systems".directory}/fullchain.pem"
      "warpgate.key:${config.security.acme.certs."connect.manic.systems".directory}/key.pem"
    ];
  };

  networking.firewall.allowedTCPPorts = [
    6767
    5432
  ];
}
