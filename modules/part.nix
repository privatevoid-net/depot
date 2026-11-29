{ config, lib, ... }:

let
  group = imports: { inherit imports; };

  allModules = lib.mapAttrs (name: _: ./${name})
    (lib.filterAttrs (_: type: type == "directory") (builtins.readDir ./.));
in

{
  flake.nixosModules = with config.flake.nixosModules; allModules // {
    machineBase = group [
      agenix
      enterprise
      maintenance
      minimal
      nixos-core
      nixpkgs-config
      port-magic
      reflection
      shell-config
      ssh
      systemd-extras
    ];

    serverBase = group [
      machineBase
      alloy-structured-metrics
      ascensions
      consul-distributed-services
      consul-service-registry
      effect-receiver
      external-storage
      fail2ban
      hardened
      motd
      networking
      nix-config
      system-recovery
      tested
    ];

    containerBase = group [
      machineBase
      networking
      nix-config
    ];

    backboneBase = group [
      serverBase
    ];
  };
}
