{ lib, ... }:

{
  boot.kernel.sysctl = {
    "kernel.yama.ptrace_scope" = 1;
    "kernel.kptr_restrict" = 2;

    "net.ipv4.conf.all.rp_filter" = 1;
    "net.ipv4.conf.default.rp_filter" = 1;

    "net.ipv4.conf.all.send_redirects" = false;
    "net.ipv4.conf.default.send_redirects" = false;
  };
  clan.core.vars.generators.user-password-root.script = lib.mkForce ''
    set +o pipefail
    base64 -w0 /dev/random | head -c 256 > $out/user-password
    set -u pipefail
    mkpasswd -s < $out/user-password > $out/user-password-hash
  '';
}
