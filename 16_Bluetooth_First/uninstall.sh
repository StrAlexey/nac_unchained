#!/bin/sh
# NAC UNCHAINED, an addition of our own - 16_Bluetooth_First - uninstaller (made by own-features/mk.sh). Never reboots by itself.
R=${NACU_ROOT:-}
HERE=$(cd "$(dirname "$0")" && pwd); ROOT=$(cd "$HERE/.." && pwd)
FEAT=$R/opt/nac-unchained/features/16-bluetooth-first
say() { echo "[NAC UNCHAINED/16] $*"; }
[ -n "$R" ] || [ "$(id -u)" = 0 ] || { echo "run as root" >&2; exit 1; }
trap '' HUP PIPE         # a dropped SSH or telnet link must not cut it in the middle
nacu_show() { :; }
if [ -f "$ROOT/_framework/hold.sh" ]; then . "$ROOT/_framework/hold.sh"; nacu_hold 16-uninstall; fi
mount -o remount,rw / 2>/dev/null
mkdir -p "$FEAT"
[ -f "$FEAT/feature-apply.sh" ] || cp "$HERE/payload/"* "$FEAT/"
if touch "$FEAT/DISABLED" && sh "$FEAT/feature-apply.sh"; then :; else
    say "!! NOT everything could be undone - see the lines with !! above; it stays as DISABLED and is tried again at every start"; exit 1; fi
rm -rf "${FEAT:?}"
[ -f "$ROOT/_framework/uninstall-framework.sh" ] && sh "$ROOT/_framework/uninstall-framework.sh"
sync
say "removed"
nacu_show
exit 0
