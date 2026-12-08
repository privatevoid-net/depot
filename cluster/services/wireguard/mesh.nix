{ cluster, config, depot, lib, ... }:
let
  inherit (config.networking) hostName;

  link = cluster.config.hostLinks.${hostName}.mesh;

  mkPeer = peerName: let
    peerLink = cluster.config.hostLinks.${peerName}.mesh;
    inherit (depot.hours.${peerName}) interfaces;
  in {
    publicKey = peerLink.extra.pubKey;
    allowedIPs = [
      "${peerLink.extra.meshIp}/32"
      "${interfaces.vstub.addr}/32"
    ] ++ peerLink.extra.extraRoutes
    ++ lib.optional (interfaces ? vbridge) "${interfaces.vbridge.addr}/24";
    endpoint = peerLink.tuple;
  };
in
{
  networking = {
    firewall = {
      trustedInterfaces = [ "wgmesh" ];
      allowedUDPPorts = [ link.port ];
    };

    wireguard = {
      enable = true;
      interfaces.wgmesh = {
        ips = [ "${link.extra.meshIp}/24" ];
        listenPort = link.port;
        privateKeyFile = cluster.config.services.wireguard.secrets.meshPrivateKey.path;
        peers = map mkPeer (cluster.config.services.wireguard.otherNodes.mesh hostName);
      };
    };
  };
}
