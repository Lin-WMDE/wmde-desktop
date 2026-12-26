#!/bin/bash
# Runs the functions of wmde-desktop.install with stand-ins for systemctl and pacman: which
# units are switched off again when the package goes.
# Usage: tests/units.sh   (exit status 0 = every case passed)
set -u
FORK=$(cd "$(dirname "$0")/.." && pwd)
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
failed=0

# The stand-ins keep the enabled units as files in $T/on; $T/asdeps names the packages that
# came in as dependencies, $T/needed the packages that need modemmanager.
systemctl() {
  case $1 in
    is-enabled) [[ -e $T/on/$2 ]] ;;
    enable) touch "$T/on/$2" ;;
    disable) rm -f "$T/on/$2" ;;
    *) echo "unexpected: systemctl $*" >&2; return 1 ;;
  esac
}
pacman() {
  case $1 in
    -Qdq) grep -qxF "$2" "$T/asdeps" ;;
    -Qi) printf 'Name            : %s\nRequired By     : %s\nOptional For    : networkmanager\n' "$2" "$(<"$T/needed")" ;;
    *) echo "unexpected: pacman $*" >&2; return 1 ;;
  esac
}

. "$FORK/wmde-desktop.install"
_enabled_units=$T/lib/wmde/wmde-desktop.units

fresh() {
  rm -rf "$T/on" "$T/lib"
  mkdir -p "$T/on"
  : >"$T/asdeps"
  echo "wmde-desktop  wmde-modemmanager-daemon" >"$T/needed"
}

# expect <case> <units left on, space separated>
expect() {
  local left
  left=$(LC_ALL=C ls "$T/on" | tr '\n' ' ')
  if [[ ${left% } == "$2" && ! -e $T/lib/wmde ]]; then
    echo "ok   $1"
  else
    echo "FAIL $1: on: ${left:-none}, list: $(cat "$_enabled_units" 2>/dev/null)"
    failed=1
  fi
}

fresh
post_install
pre_remove
expect "installed and removed: nothing is left on" ""

fresh
systemctl enable ModemManager.service
post_install
pre_remove
expect "a unit that was on before stays on" "ModemManager.service"

fresh
systemctl enable ModemManager.service
systemctl enable linux-modules-cleanup.service
printf 'kernel-modules-hook\nmodemmanager\n' >"$T/asdeps"
post_upgrade 1.12.5.4-1 1.12.4.0-1
pre_remove
expect "upgraded from a version without the list: ModemManager goes with WMDE" ""

fresh
systemctl enable ModemManager.service
systemctl enable linux-modules-cleanup.service
printf 'kernel-modules-hook\nmodemmanager\n' >"$T/asdeps"
echo "modemmanager-qt  wmde-desktop  wmde-modemmanager-daemon" >"$T/needed"
post_upgrade 1.12.5.4-1 1.12.4.0-1
pre_remove
expect "the same with Plasma around: ModemManager stays on" "ModemManager.service"

fresh
systemctl enable ModemManager.service
systemctl enable linux-modules-cleanup.service
post_upgrade 1.12.5.1-1 1.12.4.0-1
pre_remove
expect "the user's own kernel-modules-hook outlives an upgrade and a removal" "ModemManager.service linux-modules-cleanup.service"

fresh
printf 'kernel-modules-hook\nmodemmanager\n' >"$T/asdeps"
post_upgrade 1.12.6.0-1 1.12.5.1-1
pre_remove
expect "a later upgrade switches nothing on" ""

fresh
pre_remove
expect "removed without a list" ""

exit $failed
