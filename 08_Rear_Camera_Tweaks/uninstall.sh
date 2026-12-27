#!/bin/sh
# ============================================================================
# NAC UNCHAINED - 08 Rear Camera Tweaks - uninstaller (version 2, 22.12.2026: an
# undo that cannot start - no room in /opt - is said; version 1, 08.12.2026)
# Run as root ON THE NAC:   sh 08_Rear_Camera_Tweaks/uninstall.sh [--no-reboot]
# Removes only this feature's own files: its part of the shared LD_PRELOAD list of
# parkaid, its two units and their links in oip-cpi-mandatory.target.wants (the
# guard stops at once), and /opt/nac-unchained/features/08-rear-camera. No stock
# file was ever written by 08, so after the reboot the NAC is stock.
# Until the reboot the camera keeps the look of this boot: parkaid keeps our
# library, the switch /tmp/nacu08-cam and our QML of the camera screen (a mount of
# this boot) stay - taking them off now would squeeze the wide camera picture.
# Reboot right after it.
# Other NAC UNCHAINED features keep working. The shared framework goes too only
# when no feature is left. --no-reboot: do not ask (used by uninstall-all.sh).
# Check afterwards (read-only, after the reboot): sh 08_Rear_Camera_Tweaks/check-clean.sh
# NACU_ROOT / NACU_TMP are only for tests on a PC (empty on the NAC).
# ============================================================================
R=${NACU_ROOT:-}
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/.." && pwd)
BASE=$R/opt/nac-unchained
ID=08-rear-camera
FEAT=$BASE/features/$ID
ASK=1; [ "$1" = "--no-reboot" ] && ASK=0
say() { echo "[NAC UNCHAINED/08] $*"; }
# payload/ of this folder may be packed into pack.bin: it is opened (_framework/open.sh, into the RAM, gone when this
# script ends) only when a script of the installation is missing and the one of this folder is needed. $SRC is the
# folder to take it from; when the pack cannot be opened, the lines below say what could not be copied
SRC=$HERE; SRC_ASKED=0
open_src() {
    [ "$SRC_ASKED" = 0 ] || return 0
    SRC_ASKED=1
    [ -f "$HERE/pack.bin" ] || return 0
    [ -f "$ROOT/_framework/open.sh" ] || { say "note: _framework/open.sh not found - copy the whole NAC_UNCHAINED folder"; return 0; }
    . "$ROOT/_framework/open.sh"
    nacu_open "$HERE" || say "note: $NACU_OPEN_WHY"
    return 0
}

[ -n "$R" ] || [ "$(id -u)" = 0 ] || { echo "run as root" >&2; exit 1; }
# from here on it writes: a dropped telnet or SSH link must not cut it in the middle (_framework/hold.sh)
nacu_show() { :; }
if [ -f "$ROOT/_framework/hold.sh" ]; then . "$ROOT/_framework/hold.sh"; nacu_hold 08-uninstall; fi
mount -o remount,rw /

# a damaged installation (no feature-apply.sh there): undo with the one from this folder
# (whole or not at all: a cut one would run here and at every boot)
if [ ! -f "$FEAT/feature-apply.sh" ]; then
    open_src
    mkdir -p "$FEAT" && cp "$SRC/payload/feature-apply.sh" "$FEAT/new" && sed -i 's/\r$//' "$FEAT/new" &&
        sed 's/\r$//' "$SRC/payload/feature-apply.sh" | cmp -s - "$FEAT/new" && mv -f "$FEAT/new" "$FEAT/feature-apply.sh" ||
        { rm -f "${FEAT:?}/new"; rmdir "$FEAT" 2>/dev/null
          say "!! cannot copy feature-apply.sh to $FEAT (no room in /opt?) - nothing was undone, 08 stays as it is."; exit 1; }
fi
# ... and one whose framework lost preload-sync.sh while the shared list still names our
# library: the framework of this copy is put back - only it takes the library out of the list
# (it goes again at the end when no feature is left). As the uninstallers of 02, 04 and 06 do.
SHARED=$R/etc/systemd/system/ovip-parking-aid.service.d/zz-nacu-preload.conf
if [ ! -f "$BASE/preload-sync.sh" ] && grep -qF "/features/$ID/" "$SHARED" 2>/dev/null && [ -f "$ROOT/_framework/install-framework.sh" ]; then
    say "the framework's preload-sync.sh is missing - the framework of this copy is put back for the undo"
    sh "$ROOT/_framework/install-framework.sh"
fi
# without this mark feature-apply.sh would apply everything again instead of undoing it
touch "$FEAT/DISABLED" || { say "!! cannot write $FEAT/DISABLED (no room in /opt?) - nothing was undone, 08 stays as it is."; exit 1; }
sh "$FEAT/feature-apply.sh"; rc=$?        # units and links away (the guard stops), our part out of the list
sh "$FEAT/feature-apply.sh" --status
if [ "$rc" != 0 ]; then
    # keep the feature (marked DISABLED): nothing of it starts at boot, the boot hook
    # retries the undo at every start, and running this uninstaller again finishes the job
    systemctl daemon-reload
    sync
    say "!! NOT everything could be undone - see the lines with !! above."
    say "!! The feature stays registered as DISABLED: nothing of it starts at boot, and the NAC retries the undo at every boot."
    exit 1
fi
rm -rf "$FEAT"
if [ -e "$FEAT" ]; then
    say "!! cannot remove $FEAT - run this uninstaller again"
    exit 1
fi
say "feature removed"
# the shared LD_PRELOAD list once more, now without anything of 08
if [ -f "$BASE/preload-sync.sh" ]; then
    sh "$BASE/preload-sync.sh" || say "!! the shared LD_PRELOAD list could not be written again (the line with !! above) - the next boot tries again"
fi

if [ -f "$ROOT/_framework/uninstall-framework.sh" ]; then
    sh "$ROOT/_framework/uninstall-framework.sh"
elif [ -z "$(ls -A "$BASE/features" 2>/dev/null)" ]; then
    rm -f "$R/etc/systemd/system/basic.target.wants/nac-unchained.service" "$R/etc/systemd/system/nac-unchained.service" "$BASE/boot-apply.sh"
    say "no NAC UNCHAINED feature left - framework removed"
fi
systemctl daemon-reload
sync
say "our library leaves parkaid, our QML the camera screen with the next reboot - then the camera is stock"
say "(until then it keeps the look of this boot)"

nacu_show
[ "$ASK" = 1 ] || exit 0
printf "[NAC UNCHAINED/08] Reboot the NAC now? [y/N] "
read -r a
# over telnet the answer may arrive as "y" + carriage return: anything that starts with y counts
case "$a" in [yY]*) say "rebooting..."; sync
    # a session over SSH has no address of the system bus, and the NAC's reboot needs it
    DBUS_SYSTEM_BUS_ADDRESS=${DBUS_SYSTEM_BUS_ADDRESS:-unix:path=/run/dbus/system_bus_socket} reboot ||
        say "!! the NAC did not take the reboot - switch it off and on" ;;
esac
exit 0
