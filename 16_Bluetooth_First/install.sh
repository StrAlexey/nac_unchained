#!/bin/sh
# NAC UNCHAINED, an addition of our own - 16_Bluetooth_First - installer (made by own-features/mk.sh). Only for firmware 44.06.44.22.
#     sh 16_Bluetooth_First/install.sh [--reset]       run again = update; your config stays unless --reset. Never reboots by itself.
# NACU_ROOT / NACU_TMP are only for tests on a PC.
R=${NACU_ROOT:-}
HERE=$(cd "$(dirname "$0")" && pwd); ROOT=$(cd "$HERE/.." && pwd)
FEAT=$R/opt/nac-unchained/features/16-bluetooth-first
say() { echo "[NAC UNCHAINED/16] $*"; }
die() { echo "[NAC UNCHAINED/16] ERROR: $*" >&2; exit 1; }
put() {      # FILE NAME: whole or not at all
    to=${FEAT:?}/${2:?}
    cp "$1" "$to.new" && cmp -s "$1" "$to.new" && mv -f "$to.new" "$to" || die "cannot copy $2 (no room in /opt?)"
}
[ -n "$R" ] || [ "$(id -u)" = 0 ] || die "run as root"
for f in install-framework.sh fw-detect.sh; do [ -f "$ROOT/_framework/$f" ] || die "_framework/$f not found - copy _framework next to this folder"; done
. "$ROOT/_framework/fw-detect.sh"
fw_confirm 16 "$ROOT" 16 || exit 1
sh "$HERE/payload/feature-apply.sh" --fits || die "this NAC is not the one this feature is made for - nothing installed"
trap '' HUP PIPE         # a dropped SSH or telnet link must not cut it in the middle
nacu_show() { :; }
if [ -f "$ROOT/_framework/hold.sh" ]; then . "$ROOT/_framework/hold.sh"; nacu_hold 16-install; fi
sh "$ROOT/_framework/install-framework.sh" || die "framework install failed"
mount -o remount,rw / 2>/dev/null
mkdir -p "$FEAT" || die "cannot make $FEAT"
for f in "$HERE"/payload/* "$HERE"/bin/*; do
    [ -f "$f" ] || continue
    n=${f##*/}
    if [ "$n" = config ] && [ -f "$FEAT/config" ] && [ "$1" != --reset ]; then say "keeping your $FEAT/config (--reset to overwrite)"; continue; fi
    put "$f" "$n"
done
chmod 755 "$FEAT" "$FEAT"/*.sh
rm -f "${FEAT:?}/DISABLED"
sync
if sh "$FEAT/feature-apply.sh"; then rc=0; else rc=1; fi
sync
sh "$FEAT/feature-apply.sh" --status
[ "$rc" = 0 ] || { say "!! NOT INSTALLED COMPLETELY - see the lines with !! above. Undo: sh 16_Bluetooth_First/uninstall.sh"; exit 1; }
say "done: it works at once, no reboot is needed; its log: /tmp/nacu16-first.log"
nacu_show
exit 0
