#!/bin/sh
# ============================================================================
# NAC UNCHAINED - 09 Themes Menus - uninstaller (version 1.0.2, 22.12: an undo that
# cannot start - no room in /opt - is said; version 1.0.1, 07.12: the words
# of the other features; what it does is unchanged; version 1, 01.12)
# Run as root ON THE NAC:   sh 09_Themes_Menus/uninstall.sh [--no-reboot]
# Removes only this feature's own files: our two units and their links in
# focussed.target.wants, and /opt/nac-unchained/features/09-themes-menus (with
# its copy of the stock theme module and the pictures of themes 7 and 8). The
# mounts of this boot are taken off at once (lazily when a running program
# holds them). No stock file was ever written by 09, so after the reboot the NAC
# is stock: themes 3 and 5 in their stock places, 7 and 8 empty rows again.
# Until the reboot the running programs keep the theme module they loaded, and a
# theme 7 or 8 that is selected now shows without its pictures.
# Other NAC UNCHAINED features keep working. The shared framework goes too only
# when no feature is left. --no-reboot: do not ask (used by uninstall-all.sh).
# Check afterwards (read-only, after the reboot): sh 09_Themes_Menus/check-clean.sh
# NACU_ROOT / NACU_TMP are only for tests on a PC (empty on the NAC).
# ============================================================================
R=${NACU_ROOT:-}
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/.." && pwd)
BASE=$R/opt/nac-unchained
ID=09-themes-menus
FEAT=$BASE/features/$ID
ASK=1; [ "$1" = "--no-reboot" ] && ASK=0
say() { echo "[NAC UNCHAINED/09] $*"; }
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
if [ -f "$ROOT/_framework/hold.sh" ]; then . "$ROOT/_framework/hold.sh"; nacu_hold 09-uninstall; fi
mount -o remount,rw /

# a damaged installation (scripts missing there): undo with the scripts of this folder
# (whole or not at all: a cut one would run here and at every boot)
for s in feature-apply.sh apply.sh; do
    [ -f "$FEAT/$s" ] && continue
    open_src
    mkdir -p "$FEAT" && cp "$SRC/payload/$s" "$FEAT/new" && sed -i 's/\r$//' "$FEAT/new" &&
        sed 's/\r$//' "$SRC/payload/$s" | cmp -s - "$FEAT/new" && mv -f "$FEAT/new" "$FEAT/$s" && continue
    rm -f "${FEAT:?}/new"; rmdir "$FEAT" 2>/dev/null
    say "!! cannot copy $s to $FEAT (no room in /opt?) - nothing was undone, 09 stays as it is."
    exit 1
done
# without this mark feature-apply.sh would apply everything again instead of undoing it
touch "$FEAT/DISABLED" || { say "!! cannot write $FEAT/DISABLED (no room in /opt?) - nothing was undone, 09 stays as it is."; exit 1; }
sh "$FEAT/feature-apply.sh"; rc=$?        # our units and links away: nothing of 09 at the next boot
sh "$FEAT/apply.sh" undo; rc2=$?          # the mounts of this boot away (lazily when in use)
sh "$FEAT/feature-apply.sh" --status
if [ "$rc" != 0 ] || [ "$rc2" != 0 ]; then
    # keep the feature (marked DISABLED): nothing of it starts at boot, and running
    # this uninstaller again finishes the job
    systemctl daemon-reload
    sync
    say "!! NOT everything could be undone - see the lines with !! above."
    say "!! The feature stays registered as DISABLED: nothing of it starts at boot, and a reboot takes"
    say "!! its mounts off - then run this uninstaller again."
    exit 1
fi
rm -rf "$FEAT"
if [ -e "$FEAT" ]; then
    say "!! cannot remove $FEAT - run this uninstaller again"
    exit 1
fi
say "feature removed"

if [ -f "$ROOT/_framework/uninstall-framework.sh" ]; then
    sh "$ROOT/_framework/uninstall-framework.sh"
elif [ -z "$(ls -A "$BASE/features" 2>/dev/null)" ]; then
    rm -f "$R/etc/systemd/system/basic.target.wants/nac-unchained.service" "$R/etc/systemd/system/nac-unchained.service" "$BASE/boot-apply.sh"
    say "no NAC UNCHAINED feature left - framework removed"
fi
systemctl daemon-reload
sync
say "the interface leaves the wrapper with the next reboot - then the themes are stock again"
say "(until then a selected theme 7 or 8 shows without its pictures)"

nacu_show
[ "$ASK" = 1 ] || exit 0
printf "[NAC UNCHAINED/09] Reboot the NAC now? [y/N] "
read -r a
# over telnet the answer may arrive as "y" + carriage return: anything that starts with y counts
case "$a" in [yY]*) say "rebooting..."; sync
    # a session over SSH has no address of the system bus, and the NAC's reboot needs it
    DBUS_SYSTEM_BUS_ADDRESS=${DBUS_SYSTEM_BUS_ADDRESS:-unix:path=/run/dbus/system_bus_socket} reboot ||
        say "!! the NAC did not take the reboot - switch it off and on" ;;
esac
exit 0
