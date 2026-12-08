rec {
  ssh = {
    enable = true;
    id.publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMC/1nLPJMYaEE4p9NGK8CJBt+HNUc7tR2WT4maBlrmh";
  };

  interfaces = {
    primary = {
      addr = "159.195.33.251";
      link = "ens3";
      prefixLength = 22;
      gatewayAddr = "159.195.32.1";
    };
    vstub = {
      addr = "10.1.0.100";
      link = "vstub";
    };
    vbridge = {
      addr = "10.2.100.254";
      link = "vbridge";
    };
  };

  hardware = {
    cpu.cores = 8;
    memory.gb = 16;
  };

  hyprspace = {
    enable = true;
    id = "12D3KooWJes58aASZZAHgeekMWft2zBXg4RpaDZzm9UoiQxeEAsy";
    listenPort = 995;
    routes = [
      "${interfaces.vstub.addr}/32"
    ];
  };

  system = "x86_64-linux";
  nixos = ./system.nix;
}
