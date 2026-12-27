#!/bin/sh
# ============================================================================
# NAC UNCHAINED - 04 Cluster navigation from the phone - uninstaller
# (version 5, 22.12: an undo that cannot start - no room in /opt - is said;
# version 4, 22.11: a framework without preload-sync.sh is put back for the
# undo; version 3, 21.11: + the shared LD_PRELOAD list: our part goes, and the
# framework writes the list again without it - also after an older 04;
# version 2, 20.11: reports what could not be undone)
# Run as root ON THE NAC:   sh 04_Cluster_Nav_From_Phone/uninstall.sh [--no-reboot]
# Stops the map program (the cluster shows the NAC map at once) and removes
# only this feature's own files: its part of the shared LD_PRELOAD list of the
# Android Auto service (and the drop-in of an older 04), its drop-in for the
# navigation, its unit and its link, the flag in /tmp,
# /opt/nac-unchained/features/04-cluster-nav (a folder only
# if this feature made it and it is empty). No stock file is touched by 04,
# so after the reboot the NAC is as before it. Other NAC UNCHAINED features
# keep working. The shared framework goes too only when no feature is left.
# The frame tap leaves the Android Auto service - and the hook the navigation
# (without the flag it changes nothing) - with the reboot
# (--no-reboot: do not ask, used by uninstall-all.sh).
# Check afterwards (read-only): sh 04_Cluster_Nav_From_Phone/check-clean.sh
# NACU_ROOT is only for tests on a PC (empty on the NAC).
# ============================================================================
R=${NACU_ROOT:-}
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/.." && pwd)
BASE=$R/opt/nac-unchained
FEAT=$BASE/features/04-cluster-nav
ASK=1; [ "$1" = "--no-reboot" ] && ASK=0
say() { echo "[NAC UNCHAINED/04] $*"; }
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
if [ -f "$ROOT/_framework/hold.sh" ]; then . "$ROOT/_framework/hold.sh"; nacu_hold 04-uninstall; fi
mount -o remount,rw /

# a damaged installation (no feature-apply.sh there): undo with the one from this folder
# (whole or not at all: a cut one would run here and at every boot)
if [ ! -f "$FEAT/feature-apply.sh" ]; then
    open_src
    mkdir -p "$FEAT" && cp "$SRC/payload/feature-apply.sh" "$FEAT/new" && sed -i 's/\r$//' "$FEAT/new" &&
        sed 's/\r$//' "$SRC/payload/feature-apply.sh" | cmp -s - "$FEAT/new" && mv -f "$FEAT/new" "$FEAT/feature-apply.sh" ||
        { rm -f "${FEAT:?}/new"; rmdir "$FEAT" 2>/dev/null
          say "!! cannot copy feature-apply.sh to $FEAT (no room in /opt?) - nothing was undone, 04 stays as it is."; exit 1; }
fi
# ... and one whose framework lost preload-sync.sh while the shared list still names our
# library: the framework of this copy is put back - only it takes the library out of the list
# (it goes again at the end when no feature is left)
SHARED=$R/etc/systemd/system/oip-pi-androidauto.service.d/zz-nacu-preload.conf
if [ ! -f "$BASE/preload-sync.sh" ] && grep -qF "/features/04-cluster-nav/" "$SHARED" 2>/dev/null && [ -f "$ROOT/_framework/install-framework.sh" ]; then
    say "the framework's preload-sync.sh is missing - the framework of this copy is put back for the undo"
    sh "$ROOT/_framework/install-framework.sh"
fi
# without this mark feature-apply.sh would apply everything again instead of undoing it
touch "$FEAT/DISABLED" || { say "!! cannot write $FEAT/DISABLED (no room in /opt?) - nothing was undone, 04 stays as it is."; exit 1; }
sh "$FEAT/feature-apply.sh"; rc=$?        # stops the program, removes our files from /etc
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
rm -rf "$FEAT"
say "feature removed"
# the shared LD_PRELOAD list once more, now without anything of 04 (when an older 04 was
# installed next to a newer feature, the list may have kept the older 04's library)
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
say "the frame tap leaves the Android Auto service, and the hook the navigation, with the next reboot"

nacu_show
[ "$ASK" = 1 ] || exit 0
printf "[NAC UNCHAINED/04] Reboot the NAC now? [y/N] "
read -r a
# over telnet the answer may arrive as "y" + carriage return: anything that starts with y counts
case "$a" in [yY]*) say "rebooting..."; sync
    # a session over SSH has no address of the system bus, and the NAC's reboot needs it
    DBUS_SYSTEM_BUS_ADDRESS=${DBUS_SYSTEM_BUS_ADDRESS:-unix:path=/run/dbus/system_bus_socket} reboot ||
        say "!! the NAC did not take the reboot - switch it off and on" ;;
esac
exit 0
