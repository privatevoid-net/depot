{
  services.nginx = {
    nodes.host = [ "checkmate" "grail" "thousandman" "VEGAS" "prophet" ];
    nixos.host = [
      ./nginx.nix
      ./drop-bots.nix
      ./protection.nix
    ];
  };
}
