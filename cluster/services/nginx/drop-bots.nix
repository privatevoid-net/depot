{ lib, ... }:

{
  options.services.nginx.virtualHosts = lib.mkOption {
    type = lib.types.attrsOf (lib.types.submodule {
      extraConfig = ''
        if ($drop_ua = 1) {
          return 444;
        }
      '';
    });
  };

  config = {
    services.nginx.appendHttpConfig = ''
      map $http_user_agent $drop_ua {
        default 0;
        "~\bmanic-bot\b" 0;
        "~\bhttps://continuwuity\.org\b" 0;
        "~\bSynapse\b" 0;
        "~\btuwunel\b" 0;
        "~*Windows NT 6\.[0-9]" 1;
        "~*Android [56]\.0" 1;
        "~*Chrome/13[0-4]\." 1;
        "~*Chrome/1[0-2][0-9]\." 1;
        "~*Chrome/[0-9][0-9]\." 1;
        "~*Chrome/[0-9]\." 1;
        "~*Firefox/[0-9][0-9]\." 1;
        "~*Firefox/[0-9]\." 1;
        ~*TerraCotta 1;
        "~*Hello from Palo Alto Networks" 1;
        "~*Edg/[0-9]" 1;
        "~*Trident/[0-9]" 1;
        "~*https://[a-z0-9-]*\.ai/" 1;
        "~\b[A-Za-z0-9-]+[Bb]ot\b" 1;
        "~\b[A-Za-z0-9-]+[Ss]pider\b" 1;
        "~\b[A-Za-z0-9-]+[Cc]rawler\b" 1;
        "~\bmeta-[a-z-]+\b" 1;
        }
    '';

    environment.etc."fail2ban/filter.d/nginx-drop-status-444.conf".text = ''
      [Definition]
      journalmatch = _SYSTEMD_UNIT=nginx.service + _COMM=nginx + SYSLOG_IDENTIFIER=nginx_access
      failregex = class=default vhost=.* remote_addr=<ADDR> .* status=444 .*
    '';

    services.fail2ban.jails.nginx.settings = {
      filter = "nginx-drop-status-444";
      banaction = "xdp";
      findtime = "3600";
      maxretry = "1";
      bantime = "168h";
      "bantime.maxtime" = "8760h";
      "bantime.rndtime" = "24h";
      "bantime.factor" = "4";
    };
  };
}
