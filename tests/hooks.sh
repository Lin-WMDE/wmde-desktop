#!/bin/bash
# Runs the pacman hook scripts of lib/ against a fake /etc and /run inside an unprivileged
# user+mount namespace: the real system is never touched and no root is needed.
# Usage: tests/hooks.sh   (exit status 0 = every case passed; the work dir is kept on failure)
set -u
FORK=$(cd "$(dirname "$0")/.." && pwd)
T=$(mktemp -d)
mkdir -p "$T/bin"
printf '#!/bin/sh\necho "LOGGER: $*" >> %s/logger.out\n' "$T" > "$T/bin/logger"
chmod +x "$T/bin/logger"

# Synthetic stock pacman.conf shaped like Arch's (old and new versions).
stock_old() {
cat <<'EOF'
#
# /etc/pacman.conf
#
[options]
#RootDir     = /
HoldPkg     = pacman glibc
Architecture = auto
#IgnorePkg   =
CheckSpace
ParallelDownloads = 5
DownloadUser = alpm
SigLevel    = Required DatabaseOptional
LocalFileSigLevel = Optional

[core]
Include = /etc/pacman.d/mirrorlist

[extra]
Include = /etc/pacman.d/mirrorlist

#[multilib-testing]
#Include = /etc/pacman.d/mirrorlist

#[multilib]
#Include = /etc/pacman.d/mirrorlist

#[custom]
#SigLevel = Optional TrustAll
#Server = file:///home/custompkgs
EOF
}
stock_new() {
  # The new version adds an option and rewords a comment.
  stock_old | sed 's/^ParallelDownloads = 5$/ParallelDownloads = 5\nDisableSandboxSyscalls/; s/^# \/etc\/pacman.conf$/# \/etc\/pacman.conf (new)/'
}
installer_edit() {
  sed 's/^#\[multilib\]$/[multilib]/; /^\[multilib\]$/{n;s/^#Include/Include/}'
  printf '\n[wmde]\nSigLevel = Required\nServer = https://wmde.fun/repo\n'
}
GEO='Server = https://geo.mirror.pkgbuild.com/$repo/os/$arch'

# Synthetic nsswitch.conf shaped like Arch's filesystem package (old and new versions), and
# the hosts entry wmde-session's .install writes.
nss_old() {
cat <<'EOF'
# Name Service Switch configuration file.
passwd: files systemd
group: files [SUCCESS=merge] systemd
shadow: files systemd

publickey: files

hosts: mymachines resolve [!UNAVAIL=return] files myhostname dns
networks: files

protocols: files
services: files
EOF
}
nss_new() {
  # The new version adds a database and rewords the header.
  nss_old | sed 's/^services: files$/services: files\nnetgroup: files/; s/^# Name Service Switch configuration file\.$/# Name Service Switch configuration file (new)./'
}
session_mdns() {
  sed -E '/^[[:space:]]*hosts:/s/([[:space:]:])(resolve|dns)([[:space:]]|$)/\1mdns_minimal [NOTFOUND=return] \2\3/'
}
MDNS_HOSTS='hosts: mymachines mdns_minimal [NOTFOUND=return] resolve [!UNAVAIL=return] files myhostname dns'

check() { if eval "$2"; then echo "  ok: $1"; else echo "  FAIL: $1"; echo "$1" >> "$T/fails"; fi; }

run_case() {
  local name=$1 setup=$2 asserts=$3 etc="$T/$1/etc"
  mkdir -p "$etc/pacman.d"
  echo "== $name"
  ( cd "$etc" && eval "$setup" )
  unshare -rm bash -c '
    mount --bind "$1" /etc && PATH="$2:$PATH" "$3"
  ' _ "$etc" "$T/bin" "$FORK/lib/pacnew-merge" | sed 's/^/  out: /'
  ( cd "$etc" && eval "$asserts" )
}

run_case geo-mirror \
  'echo "$GEO" > pacman.d/mirrorlist; echo "Server = x" > pacman.d/mirrorlist.pacnew' \
  'check "pacnew dropped" "[[ ! -e pacman.d/mirrorlist.pacnew ]]"; check "mirrorlist kept" "[[ \$(cat pacman.d/mirrorlist) == \"\$GEO\" ]]"'

run_case edited-mirror \
  'printf "%s\nServer = https://mirror.example/\$repo/os/\$arch\n" "$GEO" > pacman.d/mirrorlist; echo "Server = x" > pacman.d/mirrorlist.pacnew' \
  'check "pacnew left" "[[ -e pacman.d/mirrorlist.pacnew ]]"'

run_case conf-clean \
  'stock_old | installer_edit > pacman.conf; stock_new > pacman.conf.pacnew' \
  'check "pacnew gone" "[[ ! -e pacman.conf.pacnew ]]"; check "old kept" "[[ -e pacman.conf.wmde-old ]]";
   check "new option in" "grep -qx DisableSandboxSyscalls pacman.conf";
   check "new comment in" "grep -qx \"# /etc/pacman.conf (new)\" pacman.conf";
   check "multilib on" "grep -A1 -x \"\\[multilib\\]\" pacman.conf | grep -qx \"Include = /etc/pacman.d/mirrorlist\"";
   check "wmde kept" "grep -A2 -x \"\\[wmde\\]\" pacman.conf | grep -qx \"Server = https://wmde.fun/repo\"";
   check "one wmde" "[[ \$(grep -cx \"\\[wmde\\]\" pacman.conf) == 1 ]]";
   check "no temp left" "! ls -a | grep -q \"^.pacman.conf.wmde\"";
   check "mode 644" "[[ \$(stat -c %a pacman.conf) == 644 ]]";
   echo "  --- result:"; sed -n "/^\\[options\\]/,\$p" pacman.conf | grep -v "^#" | grep -v "^$" | sed "s/^/    /"'

run_case conf-multilib-off \
  'stock_old | installer_edit | sed "s/^\[multilib\]$/#[multilib]/; /^#\[multilib\]$/{n;s/^Include/#Include/}" > pacman.conf; stock_new > pacman.conf.pacnew' \
  'check "replaced" "[[ ! -e pacman.conf.pacnew ]]"; check "multilib stays off" "! grep -qx \"\\[multilib\\]\" pacman.conf"'

run_case conf-ignorepkg \
  'stock_old | installer_edit | sed "s/^#IgnorePkg   =$/IgnorePkg = linux/" > pacman.conf; stock_new > pacman.conf.pacnew' \
  'check "pacnew left" "[[ -e pacman.conf.pacnew ]]"; check "conf untouched" "grep -qx \"IgnorePkg = linux\" pacman.conf"; check "no old" "[[ ! -e pacman.conf.wmde-old ]]"'

run_case conf-own-repo \
  'stock_old | installer_edit > pacman.conf; printf "\n[wmde-dev]\nSigLevel = Never\nServer = http://172.17.6.1/repo\n" >> pacman.conf; stock_new > pacman.conf.pacnew' \
  'check "pacnew left" "[[ -e pacman.conf.pacnew ]]"'

run_case nss-mdns \
  'nss_old | session_mdns > nsswitch.conf; nss_new > nsswitch.conf.pacnew' \
  'check "pacnew gone" "[[ ! -e nsswitch.conf.pacnew ]]"; check "old kept" "[[ -e nsswitch.conf.wmde-old ]]";
   check "new database in" "grep -qx \"netgroup: files\" nsswitch.conf";
   check "mdns before resolve" "grep -qxF \"\$MDNS_HOSTS\" nsswitch.conf";
   check "mdns once" "[[ \$(grep -o mdns_minimal nsswitch.conf | wc -l) == 1 ]]";
   check "mode 644" "[[ \$(stat -c %a nsswitch.conf) == 644 ]]"'

run_case nss-no-mdns \
  'nss_old > nsswitch.conf; nss_new > nsswitch.conf.pacnew' \
  'check "replaced" "[[ ! -e nsswitch.conf.pacnew ]]"; check "no mdns added" "! grep -q mdns nsswitch.conf"'

run_case nss-hand-edit \
  'nss_old | session_mdns | sed "s/^networks: files$/networks: files dns/" > nsswitch.conf; nss_new > nsswitch.conf.pacnew' \
  'check "pacnew left" "[[ -e nsswitch.conf.pacnew ]]"; check "conf untouched" "grep -qx \"networks: files dns\" nsswitch.conf";
   check "no temp left" "! ls -a | grep -q \"^.nsswitch.conf.wmde\""'

run_case other-pacnew \
  'echo x > makepkg.conf; echo y > makepkg.conf.pacnew' \
  'check "untouched" "[[ -e makepkg.conf.pacnew ]]"'

echo "== logger"
sed 's/^/  /' "$T/logger.out" 2>/dev/null

echo "== reboot-required"
R="$T/run"; mkdir -p "$R"
printf 'linux\nwmde-comp\n' | unshare -rm bash -c 'mount --bind "$1" /run && "$2"' _ "$R" "$FORK/lib/reboot-required"
printf 'mesa\nlinux\n\n' | unshare -rm bash -c 'mount --bind "$1" /run && "$2"' _ "$R" "$FORK/lib/reboot-required"
check "merged and sorted" "[[ \$(paste -sd, \"$R/wmde/reboot-required\") == linux,mesa,wmde-comp ]]"
check "mode 644" "[[ \$(stat -c %a \"$R/wmde/reboot-required\") == 644 ]]"

if [[ -e $T/fails ]]; then
  echo "== FAIL, work dir kept: $T"
  exit 1
fi
echo "== PASS"
rm -rf -- "$T"
