{ cluster, config, pkgs, ... }:
let
  inherit (cluster.config.services.mail) secrets;
in
{
  systemd = {
    services.imapfilter = {
      serviceConfig = {
        Type = "oneshot";
        DynamicUser = true;
        StateDirectory = "imapfilter/scripts";
        LoadCredential = [
          "credentials.lua:${secrets.imapfilterCredentials.path}"
        ];
      };
      path = [
        config.services.rspamd.package
      ];
      script = ''
        for script in /var/lib/imapfilter/scripts/*.lua; do
            ${pkgs.imapfilter}/bin/imapfilter -c "$script"
        done
      '';
    };
    timers.imapfilter = {
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnActiveSec = "1h";
        OnUnitInactiveSec = "1h";
        RandomizedDelaySec = "1h";
      };
    };
  };
}
