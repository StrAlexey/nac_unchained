#!/bin/sh
# ============================================================================
# NAC UNCHAINED - 03 True fullscreen - uninstaller
# Run as root ON THE NAC:   sh 03_True_Fullscreen/uninstall.sh [--no-reboot]
# Undoes only this feature, at the same small scale it was applied: our bytes
# in the Android Auto and CarPlay programs, our block in the side panel QML,
# our cfg and watcher, our library in the list of the CarPlay service.
# Other NAC UNCHAINED features keep working (changes they made in the same
# files stay). Also cleans up versions 1 and 2.
# The shared framework goes too only when no feature is left.
# Needs a reboot at the end (--no-reboot: do not ask, used by uninstall-all.sh).
# Check afterwards (read-only): sh 03_True_Fullscreen/check-clean.sh
# NACU_ROOT is only for tests on a PC (empty on the NAC).
# ============================================================================
R=${NACU_ROOT:-}
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/.." && pwd)
BASE=$R/opt/nac-unchained
FEAT=$BASE/features/03-fullscreen
ASK=1; [ "$1" = "--no-reboot" ] && ASK=0
say() { echo "[NAC UNCHAINED/03] $*"; }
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
mount -o remount,rw /

# a damaged installation (no feature-apply.sh there): undo with the one from this folder
if [ ! -f "$FEAT/feature-apply.sh" ]; then
    open_src
    mkdir -p "$FEAT" && cp "$SRC/payload/feature-apply.sh" "$FEAT/new" && sed -i 's/\r$//' "$FEAT/new" &&
        sed 's/\r$//' "$SRC/payload/feature-apply.sh" | cmp -s - "$FEAT/new" && mv -f "$FEAT/new" "$FEAT/feature-apply.sh" ||
        { rm -f "$FEAT/new"; rmdir "$FEAT" 2>/dev/null; say "!! cannot copy feature-apply.sh to $FEAT (no room in /opt?) - nothing was undone, 03 stays as it is."; exit 1; }
fi
# without this mark feature-apply.sh would apply everything again instead of undoing it
touch "$FEAT/DISABLED" || { say "!! cannot write $FEAT/DISABLED (no room in /opt?) - nothing was undone, 03 stays as it is."; exit 1; }
sh "$FEAT/feature-apply.sh"; rc=$?   # undoes every part, only our own changes
sh "$FEAT/feature-apply.sh" --status
if [ "$rc" != 0 ]; then
    # keep the feature (marked DISABLED): the boot hook retries the undo at every
    # start, and running this uninstaller again finishes the job
    systemctl daemon-reload
    sync
    say "!! NOT everything could be undone - see the lines with !! above."
    say "!! The feature stays registered as DISABLED: the NAC retries the undo at every boot."
    say "!! Send this whole output; run this uninstaller again to finish."
    exit 1
fi
rm -rf "$FEAT"
say "feature removed (emergency copies kept in $BASE/backup/03-fullscreen)"

if [ -f "$ROOT/_framework/uninstall-framework.sh" ]; then
    sh "$ROOT/_framework/uninstall-framework.sh"
elif [ -z "$(ls -A "$BASE/features" 2>/dev/null)" ]; then
    rm -f "$R/etc/systemd/system/basic.target.wants/nac-unchained.service" "$R/etc/systemd/system/nac-unchained.service" "$BASE/boot-apply.sh"
    say "no NAC UNCHAINED feature left - framework removed"
fi
systemctl daemon-reload
sync

[ "$ASK" = 1 ] || exit 0
printf "[NAC UNCHAINED/03] Reboot the NAC now? [y/N] "
read -r a
# over telnet the answer may arrive as "y" + carriage return: anything that starts with y counts
# the NAC's reboot finds D-Bus only through this variable, and a shell that did not read /etc/profile has none
case "$a" in
    [yY]*) say "rebooting..."; sync
        DBUS_SYSTEM_BUS_ADDRESS=unix:path=/run/dbus/system_bus_socket reboot ||
            say "!! the NAC did not take the reboot. By hand: sync; systemctl --force reboot" ;;
esac
exit 0
