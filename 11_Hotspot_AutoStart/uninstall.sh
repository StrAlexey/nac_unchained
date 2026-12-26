#!/bin/sh
# ============================================================================
# NAC UNCHAINED - 11 Hotspot at the start - uninstaller (version 2, 26.12: number 11, it was 12)
# Run as root ON THE NAC:   sh 11_Hotspot_AutoStart/uninstall.sh [--no-reboot]
# Removes only this feature's own files: our unit nacu-hotspot.service, its link
# and /opt/nac-unchained/features/11-hotspot-autostart. The hotspot is left as it
# is now. The NAC's own Wi-Fi client, if this feature switched it off, is switched
# on again in the NAC's menu. The shared framework goes too only when no feature is
# left. Older features of this fork with this number or this work go too:
# 12-hotspot-autostart, 11-carplay-60fps, 13-carplay-60fps, and 11-carplay-drag of
# pull request 10 (--no-reboot: do not ask, used by uninstall-all.sh).
# Check afterwards (read-only): sh 11_Hotspot_AutoStart/check-clean.sh
# NACU_ROOT is only for tests on a PC (empty on the NAC).
# ============================================================================
R=${NACU_ROOT:-}
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/.." && pwd)
BASE=$R/opt/nac-unchained
FEAT=$BASE/features/11-hotspot-autostart
ASK=1; [ "$1" = "--no-reboot" ] && ASK=0
say() { echo "[NAC UNCHAINED/11] $*"; }

[ -n "$R" ] || [ "$(id -u)" = 0 ] || { echo "run as root" >&2; exit 1; }
# from here on it writes: a dropped telnet or SSH link must not cut it in the middle (_framework/hold.sh)
nacu_show() { :; }
if [ -f "$ROOT/_framework/hold.sh" ]; then . "$ROOT/_framework/hold.sh"; nacu_hold 11-uninstall; fi
mount -o remount,rw /

# a damaged installation (no feature-apply.sh there): undo with the one from this folder, whole or not at all
if [ ! -f "$FEAT/feature-apply.sh" ]; then
    mkdir -p "$FEAT" && cp "$HERE/payload/feature-apply.sh" "$FEAT/new" && sed -i 's/\r$//' "$FEAT/new" &&
        sed 's/\r$//' "$HERE/payload/feature-apply.sh" | cmp -s - "$FEAT/new" && mv -f "$FEAT/new" "$FEAT/feature-apply.sh" || {
        rm -f "${FEAT:?}/new"; rmdir "$FEAT" 2>/dev/null
        say "!! cannot copy feature-apply.sh to $FEAT (no room in /opt?) - nothing was undone, 11 stays as it is."; exit 1; }
fi
# without this mark feature-apply.sh would apply everything again instead of undoing it
touch "$FEAT/DISABLED" || { say "!! cannot write $FEAT/DISABLED (no room in /opt?) - nothing was undone, 11 stays as it is."; exit 1; }
[ -n "$R" ] || systemctl stop nacu-hotspot.service 2>/dev/null
sh "$FEAT/feature-apply.sh"; rc=$?        # removes our unit and its link from /etc
sh "$FEAT/feature-apply.sh" --status
if [ "$rc" != 0 ]; then
    # keep the feature (marked DISABLED): the boot hook retries the undo at every
    # start, and running this uninstaller again finishes the job
    systemctl daemon-reload
    sync
    say "!! NOT everything could be undone - see the lines with !! above."
    say "!! The feature stays registered as DISABLED: the NAC retries the undo at every boot."
    exit 1
fi
# the older ones: each by its own undo
for o in 12-hotspot-autostart 13-carplay-60fps 11-carplay-60fps 11-carplay-drag; do
    [ -d "$BASE/features/$o" ] || continue
    if [ -f "$BASE/features/$o/feature-apply.sh" ] && touch "$BASE/features/$o/DISABLED" && sh "$BASE/features/$o/feature-apply.sh"; then
        rm -rf "${BASE:?}/features/$o"
        say "$o removed too"
    else
        sync
        say "!! $o could not be undone - see above; run this again."
        exit 1
    fi
done
rm -rf "$FEAT"
rm -f "$R/tmp/nacu11-hotspot.log" "$R/tmp/nacu11-done" "$R/tmp/nacu12-hotspot.log" "$R/tmp/nacu12-done"
say "feature removed"

if [ -f "$ROOT/_framework/uninstall-framework.sh" ]; then
    sh "$ROOT/_framework/uninstall-framework.sh"
elif [ -z "$(ls -A "$BASE/features" 2>/dev/null)" ]; then
    rm -f "$R/etc/systemd/system/basic.target.wants/nac-unchained.service" "$R/etc/systemd/system/nac-unchained.service" "$BASE/boot-apply.sh"
    say "no NAC UNCHAINED feature left - framework removed"
fi
systemctl daemon-reload
sync
say "from the next start on the hotspot stays as the NAC has it; now it is left as it is"

nacu_show
[ "$ASK" = 1 ] || exit 0
printf "[NAC UNCHAINED/11] Reboot the NAC now? [y/N] "
read -r a
# over telnet the answer may arrive as "y" + carriage return: anything that starts with y counts
case "$a" in [yY]*) say "rebooting..."; sync
    # a session over SSH has no address of the system bus, and the NAC's reboot needs it
    DBUS_SYSTEM_BUS_ADDRESS=${DBUS_SYSTEM_BUS_ADDRESS:-unix:path=/run/dbus/system_bus_socket} reboot ||
        say "!! the NAC did not take the reboot - switch it off and on" ;;
esac
exit 0
