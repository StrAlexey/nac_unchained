#!/bin/sh
# ============================================================================
# NAC UNCHAINED - 11 Hotspot at the start - installer (version 2, 26.12: number 11, it was 12)
# Run as root ON THE NAC, from the copied NAC_UNCHAINED folder:
#     sh 11_Hotspot_AutoStart/install.sh [--reset] [--no-reboot]
# What it does: the NAC's own Wi-Fi hotspot comes on by itself after every start,
# so that nobody has to do it in the menu. For wireless Android Auto and CarPlay
# (feature 02) or for anything else that joins the hotspot; 02 is not needed for it.
# Safe to run again (update / repair). Keeps your edited config unless --reset.
# Only files with our own names are added; no stock file is changed.
# Older features of this fork go with it: 12-hotspot-autostart (this one under its
# former number, its config is kept) and CarPlay 60 FPS (11-carplay-60fps, before
# 13-carplay-60fps: dropped on 26.12), which gives the stock byte back by its own undo.
# Works from the next start of the NAC (--no-reboot: do not ask, used by install-all.sh).
# NACU_ROOT is only for tests on a PC (empty on the NAC).
# ============================================================================
R=${NACU_ROOT:-}
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/.." && pwd)
FEAT=$R/opt/nac-unchained/features/11-hotspot-autostart
RESET=0; ASK=1
for a in "$@"; do
    case "$a" in
        --reset) RESET=1 ;;
        --no-reboot) ASK=0 ;;
    esac
done

say() { echo "[NAC UNCHAINED/11] $*"; }
die() { echo "[NAC UNCHAINED/11] ERROR: $*" >&2; exit 1; }
copy_in() {     # copy_in FILE NAME: FILE of the package -> NAME of the feature folder, without Windows line endings (they
                # break shell scripts and units): whole or not at all - a cut one would run at the next boot
    ci_to=${FEAT:?}/$2
    cp "$1" "$ci_to.new" && sed -i 's/\r$//' "$ci_to.new" && sed 's/\r$//' "$1" | cmp -s - "$ci_to.new" &&
        mv -f "$ci_to.new" "$ci_to" || { rm -f "$ci_to.new"; die "cannot copy $2 (no room in /opt?)"; }
}

[ -n "$R" ] || [ "$(id -u)" = 0 ] || die "run as root"
[ -f "$HERE/payload/feature-apply.sh" ] && [ -f "$HERE/payload/hotspot-run.sh" ] && [ -f "$HERE/payload/nacu-hotspot.service" ] ||
    die "payload/ (with hotspot-run.sh and nacu-hotspot.service) not found next to install.sh"
[ -f "$ROOT/_framework/install-framework.sh" ] || die "_framework/ not found - copy the whole NAC_UNCHAINED folder"

# which firmware this NAC runs: shown, and the yes asked (run by install-all.sh: only checked against
# the version that got the yes there) - _framework/fw-detect.sh. Nothing is written before this.
[ -f "$ROOT/_framework/fw-detect.sh" ] || die "_framework/fw-detect.sh not found - copy the whole current NAC_UNCHAINED folder"
. "$ROOT/_framework/fw-detect.sh"
fw_confirm 11 "$ROOT" 11 || exit 1

# from here on it writes: a dropped telnet or SSH link must not cut it in the middle (_framework/hold.sh)
nacu_show() { :; }
if [ -f "$ROOT/_framework/hold.sh" ]; then . "$ROOT/_framework/hold.sh"; nacu_hold 11-install; fi
# CarPlay 60 FPS is no longer part of this fork and had this number: its own undo first, before anything is installed
OLD=$R/opt/nac-unchained/features
for o in 13-carplay-60fps 11-carplay-60fps; do
    [ -d "$OLD/$o" ] || continue
    [ -f "$OLD/$o/feature-apply.sh" ] || die "$OLD/$o has no feature-apply.sh - it cannot be undone; nothing installed"
    mount -o remount,rw / 2>/dev/null
    was=0; [ ! -e "$OLD/$o/DISABLED" ] || was=1
    if touch "$OLD/$o/DISABLED" && sh "$OLD/$o/feature-apply.sh"; then
        rm -rf "${OLD:?}/$o"
        say "$o removed: this fork has it no more, CarPlay asks for the factory's 30 pictures a second"
    else
        [ "$was" = 1 ] || rm -f "$OLD/$o/DISABLED"
        die "$o could not be undone - see the lines with !! above; nothing installed"
    fi
done
sh "$ROOT/_framework/install-framework.sh" || die "framework install failed"

mkdir -p "$FEAT" || die "cannot make $FEAT"
# this feature under its former number: its settings come along, unless there are some already
if [ -f "$OLD/12-hotspot-autostart/config" ] && [ ! -f "$FEAT/config" ] && [ "$RESET" = 0 ]; then
    sed 's/UNCHAINED - 12 /UNCHAINED - 11 /' "$OLD/12-hotspot-autostart/config" > "$FEAT/config.new" && [ -s "$FEAT/config.new" ] &&
        mv -f "$FEAT/config.new" "$FEAT/config" || { rm -f "$FEAT/config.new"; die "cannot copy the config of 12-hotspot-autostart (no room in /opt?)"; }
fi
for f in "$HERE"/payload/*; do
    [ -f "$f" ] || continue
    n=$(basename "$f")
    if [ "$n" = config ] && [ -f "$FEAT/config" ] && [ "$RESET" = 0 ]; then
        if grep -q '^CONFIG_VERSION=1' "$FEAT/config"; then
            say "keeping your existing $FEAT/config (use --reset to overwrite)"; continue
        fi
        say "your $FEAT/config is from another version - replacing it"
    fi
    copy_in "$f" "$n"
done
chmod 755 "$FEAT/feature-apply.sh" "$FEAT/hotspot-run.sh"
rm -f "$FEAT/DISABLED"
say "feature files copied to $FEAT"
# only now the old folder goes; both would write the same unit at every boot
if [ -d "$OLD/12-hotspot-autostart" ]; then
    rm -rf "${OLD:?}/12-hotspot-autostart"
    [ ! -e "$OLD/12-hotspot-autostart" ] || die "cannot remove $OLD/12-hotspot-autostart"
    say "12-hotspot-autostart removed: this is the same feature, now with the number 11"
fi

sh "$FEAT/feature-apply.sh"; rc=$?
systemctl daemon-reload
sync
sh "$FEAT/feature-apply.sh" --status

if [ "$rc" != 0 ]; then
    say "!! NOT INSTALLED COMPLETELY - see the lines with !! above."
    say "!! Send this whole output. Undo the rest: sh 11_Hotspot_AutoStart/uninstall.sh"
    exit 1
fi
# our fork's 02 of 24.12 did this itself: two at it do no harm, but one is enough
if grep -q '^AP_AUTOSTART=' "$R/opt/nac-unchained/features/02-wireless-aa/wireless-aa-run.sh" 2>/dev/null; then
    say "note: the installed 02 is an older one that switches the hotspot on too - install the current 02 from this folder"
fi
say "done. From the next start of the NAC its hotspot comes on by itself."
say "The NAC's own Wi-Fi client (a home network) is switched off for it; a hotspot switched off in the menu stays off until the next start."
say "after a reboot: sh /opt/nac-unchained/features/11-hotspot-autostart/feature-apply.sh --status"
say "settings: $FEAT/config; log: /tmp/nacu11-hotspot.log; undo: sh 11_Hotspot_AutoStart/uninstall.sh"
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
