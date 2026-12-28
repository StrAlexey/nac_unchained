#!/bin/sh
# ============================================================================
# NAC UNCHAINED - 02 Wireless Android Auto - uninstaller (version 4, 25.12: also
# nacu02-bus, its service and its log; version 3, 22.12: an
# undo that cannot start - no room in /opt - is said; version 2, 22.11: a
# framework without preload-sync.sh is put back for the undo; version 1, 21.11)
# Run as root ON THE NAC:   sh 02_Wireless_AA_CarPlay/uninstall.sh [--no-reboot]
# Stops the watchers (they take their firewall rules out: the two of Android
# Auto, the four of wireless CarPlay) and removes only this
# feature's own files: its part of the shared LD_PRELOAD list of the Android
# Auto service (the framework writes the list again without it), its unit and
# its link, its files in /tmp, /opt/nac-unchained/features/02-wireless-aa.
# No stock file is touched by 02, so after the reboot the NAC is as before it.
# Other NAC UNCHAINED features keep working. The shared framework goes too
# only when no feature is left. The transport leaves the Android Auto service
# with the reboot (--no-reboot: do not ask, used by uninstall-all.sh); until
# then it does nothing, as nobody asks it to connect.
# Check afterwards (read-only): sh 02_Wireless_AA_CarPlay/check-clean.sh
# NACU_ROOT is only for tests on a PC (empty on the NAC).
# ============================================================================
R=${NACU_ROOT:-}
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/.." && pwd)
BASE=$R/opt/nac-unchained
FEAT=$BASE/features/02-wireless-aa
ASK=1; [ "$1" = "--no-reboot" ] && ASK=0
say() { echo "[NAC UNCHAINED/02] $*"; }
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
if [ -f "$ROOT/_framework/hold.sh" ]; then . "$ROOT/_framework/hold.sh"; nacu_hold 02-uninstall; fi
mount -o remount,rw /

# a damaged installation (no feature-apply.sh there): undo with the one from this folder
# (whole or not at all: a cut one would run here and at every boot)
if [ ! -f "$FEAT/feature-apply.sh" ]; then
    open_src
    mkdir -p "$FEAT" && cp "$SRC/payload/feature-apply.sh" "$FEAT/new" && sed -i 's/\r$//' "$FEAT/new" &&
        sed 's/\r$//' "$SRC/payload/feature-apply.sh" | cmp -s - "$FEAT/new" && mv -f "$FEAT/new" "$FEAT/feature-apply.sh" ||
        { rm -f "${FEAT:?}/new"; rmdir "$FEAT" 2>/dev/null
          say "!! cannot copy feature-apply.sh to $FEAT (no room in /opt?) - nothing was undone, 02 stays as it is."; exit 1; }
fi
# these two only take our firewall rules out at once (the rules are in the RAM: a reboot does it too) - without room for
# them the undo goes on
for s in wireless-cp-run.sh wireless-aa-run.sh; do
    [ -f "$FEAT/$s" ] && continue
    open_src
    [ -f "$SRC/payload/$s" ] || continue
    cp "$SRC/payload/$s" "$FEAT/new" && sed -i 's/\r$//' "$FEAT/new" && sed 's/\r$//' "$SRC/payload/$s" | cmp -s - "$FEAT/new" &&
        mv -f "$FEAT/new" "$FEAT/$s" || { rm -f "${FEAT:?}/new"; say "note: no room for $s in $FEAT - our firewall rules go with the reboot"; }
done
# ... and one whose framework lost preload-sync.sh while the shared list still names our
# library: the framework of this copy is put back - only it takes the library out of the list
# (it goes again at the end when no feature is left)
SHARED=$R/etc/systemd/system/oip-pi-androidauto.service.d/zz-nacu-preload.conf
if [ ! -f "$BASE/preload-sync.sh" ] && grep -qF "/features/02-wireless-aa/" "$SHARED" 2>/dev/null && [ -f "$ROOT/_framework/install-framework.sh" ]; then
    say "the framework's preload-sync.sh is missing - the framework of this copy is put back for the undo"
    sh "$ROOT/_framework/install-framework.sh"
fi
# without this mark feature-apply.sh would apply everything again instead of undoing it
touch "$FEAT/DISABLED" || { say "!! cannot write $FEAT/DISABLED (no room in /opt?) - nothing was undone, 02 stays as it is."; exit 1; }
sh "$FEAT/feature-apply.sh"; rc=$?        # stops the watcher, removes our files from /etc and our part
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
rm -f "$R/var/temp/nacu02-wireless.log" "$R/var/temp/nacu02-wireless.log.1" "$R/var/temp/nacu02-wireless.log.new"
rm -f "$R/tmp/nacu02-wireless-aa.log" "$R/tmp/nacu02-wireless-aa.log.new" "$R/tmp/nacu02-wireless-cp.log" "$R/tmp/nacu02-wireless-cp.log.new"
rm -f "$R/tmp/nacu02-track.log" "$R/tmp/nacu02-track.log.new" "$R/tmp/nacu02-trk.on" "$R/tmp/nacu02-trkp.log" "$R/tmp/nacu02-trkp.log.old" "$R/tmp/nacu02-cplink.log" "$R/tmp/nacu02-nav" "$R/tmp/nacu02-nav.new"
rm -f "$R/tmp/nacu02-cpturns" "$R/tmp/nacu02-cpturns.rejected" "$R/tmp/nacu02-cpturns.log" "$R/tmp/nacu02-cpturns.log.1"
rm -f "$R/var/lib/mms/nacu_track.db" "$R/var/lib/mms/nacu_track.db-journal"      # what the media service keeps of our player, as of every phone
rm -f "$R/tmp/nacu02-bus.log"
say "feature removed"
# the shared LD_PRELOAD list once more, now surely without anything of 02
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
say "the transport leaves the Android Auto service with the next reboot (until then nobody asks it to connect);"
say "so do the CarPlay libraries in the media and CarPlay services (their switch files are gone: they do nothing)"

nacu_show
[ "$ASK" = 1 ] || exit 0
printf "[NAC UNCHAINED/02] Reboot the NAC now? [y/N] "
read -r a
# over telnet the answer may arrive as "y" + carriage return: anything that starts with y counts
case "$a" in [yY]*) say "rebooting..."; sync
    # a session over SSH has no address of the system bus, and the NAC's reboot needs it
    DBUS_SYSTEM_BUS_ADDRESS=${DBUS_SYSTEM_BUS_ADDRESS:-unix:path=/run/dbus/system_bus_socket} reboot ||
        say "!! the NAC did not take the reboot - switch it off and on" ;;
esac
exit 0
