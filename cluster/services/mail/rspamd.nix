{ cluster, config, depot, pkgs, ... }:
let
  inherit (depot.lib.meta) domain;
  inherit (cluster.config.services.mail) secrets;
in
{
  links.redis-rspamd.useRandomAddr = true;

  services.rspamd = {
    enable = true;
    postfix.enable = true;
    localLuaRules = pkgs.writeText "rspamd.local.lua" ''
      local heuristics = require 'lua_magic/heuristics'
      local original = heuristics.text_part_heuristic
      local cache_key = 'local_html_csv_confusion'

      heuristics.text_part_heuristic = function(part, log_obj, ...)
        local ext, weight = original(part, log_obj, ...)
        if ext == 'csv' then
          local major, minor = part:get_type()
          if (major == 'text' and minor == 'html') or
              (major == 'application' and minor == 'xhtml+xml') then
            if log_obj and type(log_obj.cache_set) == 'function' then
              log_obj:cache_set(cache_key, true)
            end
            return 'html', 40
          end
        end
        return ext, weight
      end

      rspamd_config:register_symbol({
        name = 'HTML_CSV_CONFUSION',
        type = 'normal',
        score = 2.0,
        group = 'HTML',
        description = 'Scanner confusion attempt with large CSV-like body',
        callback = function(task)
          if task:cache_get(cache_key) then
            return true, 'declared_html_detected_csv'
          end
          return false
        end,
      })

      rspamd_config:register_dependency('HTML_CSV_CONFUSION', 'MIME_TYPES_CALLBACK')
    '';
    locals = {
      "dkim_signing.conf".text = ''
        enabled = true;

        domain {
          ${domain} {
            selector = "${domain}";
            path = "${secrets.dkimKey.path}";
          }
        }

        sign_authenticated = true;
        sign_local = true;
        sign_inbound = false;

        use_esld = true;
        check_pubkey = true;
        allow_username_mismatch = true;
        auth_only = true;
      '';
      "redis.conf".text = ''
        servers = "${config.links.redis-rspamd.tuple}";
      '';
      "regexp.conf".text = ''
        HTML_COMMENTS_EVASION {
          re = '/<!--.*(?:anti.?spam|obfuscat|decoy|random.*spam protection|anti.?bayes|bayesian poison)/{sa_raw_body}is';
          score = 8.0;
          description = "HTML comments describing evasion techniques";
          group = "HTML";
        }
        HTML_COMMENTS_HIDDEN_ELEMENTS {
          re = '/<!--.*(?:hidden)/{sa_raw_body}is';
          score = 3.0;
          description = "HTML comments describing hidden elements";
          group = "HTML";
        }
      '';
    };
  };

  services.redis = {
    package = pkgs.valkey;
    servers.rspamd = {
      enable = true;
      bind = config.links.redis-rspamd.ipv4;
      inherit (config.links.redis-rspamd) port;
    };
  };
}
