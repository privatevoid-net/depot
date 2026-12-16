{ config, pkgs, depot, ... }:
let
  inherit (depot.lib.identity) ldap;
  inherit (depot.lib.meta) domain;

  postfixCfg = config.services.postfix;

  # TODO: switch to proper certdir
  certDir = config.security.acme.certs."mail.${domain}".directory;

  ldapConfigBase = pkgs.writeText "dovecot-ldap.conf.ext" ''
    ldap_auth_dn_password = @DOVECOT2_LDAP_DNPASS@
  '';

  ldapConfig = "/run/dovecot2/dovecot-ldap.conf.ext";

  writeLdapConfig = pkgs.writeShellScriptBin "write-ldap-config" ''
    cp ${ldapConfigBase} ${ldapConfig}
    chmod 600 ${ldapConfig}
    ${pkgs.replace-secret}/bin/replace-secret '@DOVECOT2_LDAP_DNPASS@' "${config.age.secrets.dovecotLdapToken.path}" ${ldapConfig}
    chmod 400 ${ldapConfig}
  '';
in {

  age.secrets.dovecotLdapToken.file = ../../../secrets/dovecot-ldap-token.age;

  networking.firewall.allowedTCPPorts = [ 143 993 ];

  # who came up with this shit?
  environment.systemPackages = [
    pkgs.dovecot_pigeonhole
  ];

  services.dovecot2 = {
    enable = true;
    package = pkgs.dovecot_2_4;
    enablePAM = false;

    includeFiles = [
      ldapConfig
    ];

    settings = {
      mail_uid = "vmail";
      mail_gid = "vmail";
      dovecot_config_version = "2.4.2";
      dovecot_storage_version = "2.4.0";

      protocols = [ "imap" "lmtp" ];
      mail_driver = "maildir";
      mail_path = "/var/spool/mail/%{user}";
      ssl_server = {
        cert_file = "${certDir}/fullchain.pem";
        key_file = "${certDir}/key.pem";
      };

      auth_username_format = "%{ user | username }";

      "namespace inbox" = {
        inbox = true;
        separator = "/";
      };

      "userdb static" = {
        driver = "static";
        fields = {
          allow_all_users = true;
          uid = config.services.dovecot2.settings.mail_uid;
          gid = config.services.dovecot2.settings.mail_gid;
          home = "/var/mail/virtual/%d/%n";
        };
      };

      ldap_uris = ldap.server.url;
      ldap_base = ldap.accounts.userSearchBase;
      ldap_auth_dn = "dn=token";
      "passdb ldap" = with ldap.accounts; {
        driver = "ldap";
        bind = true;
        bind_userdn = "${uidAttribute}=%{user | username},${userSearchBase}";
        filter = "(&(objectClass=person)(${uidAttribute}=%{user | username}))";
        fields = {
          user = "%{user | username}";
        };
      };

      "service auth" = {
        "unix_listener auth" = {
          mode = "0660";
          inherit (postfixCfg) user group;
        };
      };

      "protocol lmtp".mail_plugins.sieve = true;

      sieve_extensions.fileinto = true;
      "sieve_script 00spam" = {
        driver = "file";
        path = ./sieve/spam.sieve;
        type = "before";
      };
    };
  };

  systemd.services.dovecot.serviceConfig.ExecStartPre = [ "${writeLdapConfig}/bin/write-ldap-config" ];

  environment.etc."fail2ban/filter.d/dovecot-2.4.conf".text = ''
    [INCLUDES]

    before = common.conf

    [Definition]

    _daemon = (?:dovecot(?:-auth)?|auth)

    _auth_driver = [a-z\-]+

    _auth_worker = (?:dovecot: )?auth(?:-worker)?
    _auth_worker_info = (?:%(_auth_driver)s: )?(?:conn \w+:auth(?:-worker)? \([^\)]+\): auth(?:-worker)?<\d+>: )?
    _bypass_reject_reason = (?::(?: [^\( ]*|\([^\(]*\))*)?

    prefregex = ^%(__prefix_line)s(?:%(_auth_worker)s(?:\((?:\S*,<ADDR>(?:,\S*)?|[^\)]+)\))?(?:<[^>]+>)?: )?(?:%(__pam_auth)s(?:\(dovecot:auth\))?: |(?:pop3|imap|managesieve|submission)-login: )?(?:request \[\d+\]: )?(?:Info: )?%(_auth_worker_info)s<F-CONTENT>.+</F-CONTENT>$

    failregex = ^authentication failure; logname=<F-ALT_USER1>\S*</F-ALT_USER1> uid=\S* euid=\S* tty=dovecot ruser=<F-USER>\S*</F-USER> rhost=<ADDR>(?:\s+user=<F-ALT_USER>\S*</F-ALT_USER>)?\s*$
                ^(?:Login aborted|Aborted login|Disconnected|Remote closed connection|Client has quit the connection)%(_bypass_reject_reason)s \((?:auth failed, \d+ attempts(?: in \d+ secs)?|tried to use (?:disabled|disallowed) \S+ auth|proxy dest auth failed)\)[^:]*:(?: user=<<F-USER>[^>]*</F-USER>>,)?(?: method=\S+,)? rip=<ADDR>(?:[^>]*(?:, session=<\S+>)?)\s*$
                ^pam\(\S+,<ADDR>(?:,\S*)?\): pam_authenticate\(\) failed: (?:User not known to the underlying authentication module: \d+ Time\(s\)|Authentication failure \([Pp]assword mismatch\?\)|Permission denied)\s*$
                ^(?:[a-z\-]{3,15}\(\S*,<ADDR>(?:,\S*)?\): )?(?:[Uu]nknown user|[Ii]nvalid credentials|[Pp]assword mismatch)
                ^Login aborted: (?:Connection closed|Inactivity) \(auth service reported temporary failure, \d+ attempts in \d+ secs\) \(temp_fail\): (?:user=<[^>]*>, )?(?:method=\S+, )?rip=<ADDR>
                ^Error: ldap: ldap_sasl_bind\(\) failed: Constraint violation
                <mdre-<mode>>

    mdre-aggressive = ^(?:Login aborted|Aborted login|Disconnected|Remote closed connection|Client has quit the connection)%(_bypass_reject_reason)s \((?:no auth attempts|disconnected before auth was ready,|client didn't finish \S+ auth,|disconnected during TLS handshake)(?: (?:in|waited) \d+ secs)?\)[^:]*:(?: user=<[^>]*>,)?(?: method=\S+,)? rip=<ADDR>(?:[^>]*(?:, session=<\S+>)?)\s*$

    mdre-normal =

    mode = normal

    ignoreregex =

    journalmatch = _SYSTEMD_UNIT=dovecot.service

    datepattern = {^LN-BEG}TAI64N
                  {^LN-BEG}
  '';

  services.fail2ban.jails.dovecot.settings = {
    filter = "dovecot-2.4[mode=aggressive]";
    bantime = "1h";
  };
}
