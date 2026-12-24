#!/bin/sh
# ============================================================================
# NAC UNCHAINED - 11 CarPlay 60 FPS - installer (version 2, 24.12: the number
# 11, before this 13 - an installed 13 is replaced; version 1)
# Run as root ON THE NAC, from the copied NAC_UNCHAINED folder:
#     sh 11_CarPlay_60FPS/install.sh [--reset] [--no-reboot]
# Safe to run again.
# Independent of every other NAC UNCHAINED feature: feature 03 and 05 change
# other places of the same libCarPlayAL.so.1.0.0, each feature only its own.
# Made for firmware 44.06.44.22 only.
# Shows the firmware and asks before anything is written (_framework/fw-detect.sh),
# and refuses when a place to patch is not the known one.
# Keeps your edited config in /opt/nac-unchained/features/11-carplay-60fps
# unless you pass --reset.
# Needs a reboot at the end (--no-reboot: do not ask, used by install-all.sh).
# NACU_ROOT is only for tests on a PC (empty on the NAC).
# ============================================================================
R=${NACU_ROOT:-}
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/.." && pwd)
FEAT=$R/opt/nac-unchained/features/11-carplay-60fps
RESET=0; ASK=1
for a in "$@"; do
    case "$a" in
        --reset) RESET=1 ;;
        --no-reboot) ASK=0 ;;
    esac
done

say() { echo "[NAC UNCHAINED/11] $*"; }
die() { echo "[NAC UNCHAINED/11] ERROR: $*" >&2; exit 1; }

[ -n "$R" ] || [ "$(id -u)" = 0 ] || die "run as root"
[ -f "$HERE/payload/feature-apply.sh" ] || die "payload/ not found next to install.sh"
[ -f "$ROOT/_framework/install-framework.sh" ] || die "_framework/ not found - copy the whole NAC_UNCHAINED folder"
[ -f "$R/usr/lib/ovip/Conn/libCarPlayAL.so.1.0.0" ] || die "the CarPlay library is not on this NAC"

# which firmware this NAC runs: shown, and the yes asked (run by install-all.sh: only checked against
# the version that got the yes there) - _framework/fw-detect.sh. Nothing is written before this.
[ -f "$ROOT/_framework/fw-detect.sh" ] || die "_framework/fw-detect.sh not found - copy the whole current NAC_UNCHAINED folder"
. "$ROOT/_framework/fw-detect.sh"
fw_confirm 11 "$ROOT" 11 || exit 1

# before anything is written: is every place to patch the known one?
sh "$HERE/payload/feature-apply.sh" --check || die "nothing was changed: the place to patch is not the known 44.06.44.22 one (other firmware, or another change there)"

# from here on it writes: a dropped telnet or SSH link must not cut it in the middle (_framework/hold.sh)
nacu_show() { :; }
if [ -f "$ROOT/_framework/hold.sh" ]; then . "$ROOT/_framework/hold.sh"; nacu_hold 11-install; fi
# 13-carplay-60fps is this feature under its former number: its own undo gives the stock byte back, then it goes and
# 11 takes its place (as 05 does with 11-carplay-drag). Its config is not carried over.
old13=$R/opt/nac-unchained/features/13-carplay-60fps
if [ -d "$old13" ]; then
    [ -f "$old13/feature-apply.sh" ] || die "$old13 has no feature-apply.sh - remove that folder by hand first; nothing installed"
    mount -o remount,rw / 2>/dev/null
    if touch "$old13/DISABLED" && sh "$old13/feature-apply.sh"; then
        rm -rf "${old13:?}"
        say "13-carplay-60fps removed: this is the same feature, now number 11"
    else
        rm -f "${old13:?}/DISABLED"
        die "13-carplay-60fps could not be undone - see the lines with !! above; nothing installed"
    fi
fi
sh "$ROOT/_framework/install-framework.sh" || die "framework install failed"

mkdir -p "$FEAT" || die "cannot make $FEAT"
for f in "$HERE"/payload/*; do
    n=$(basename "$f")
    if [ "$n" = config ] && [ -f "$FEAT/config" ] && [ "$RESET" = 0 ]; then
        if grep -q '^CONFIG_VERSION=1' "$FEAT/config"; then
            say "keeping your existing $FEAT/config (use --reset to overwrite)"; continue
        fi
        say "your $FEAT/config is from another version - replacing it"
    fi
    # into a file next to it, then swapped in: half a script must never run at the next boot
    # (compared: the NAC's sed does not report a write that failed on a full disk)
    to=${FEAT:?}/$n
    cp "$f" "$to.new" && sed -i 's/\r$//' "$to.new" && sed 's/\r$//' "$f" | cmp -s - "$to.new" && mv -f "$to.new" "$to" ||
        { rm -f "$to.new"; die "cannot copy $n (no room in /opt?)"; }
done
chmod 755 "$FEAT" "$FEAT/feature-apply.sh"
rm -f "$FEAT/DISABLED"
say "feature files copied to $FEAT"

sh "$FEAT/feature-apply.sh"; rc=$?
sync
sh "$FEAT/feature-apply.sh" --status

if [ "$rc" != 0 ]; then
    say "!! NOT INSTALLED COMPLETELY - see the lines with !! above."
    say "!! What failed was left as it was; a reboot does not help it."
    say "!! Send this whole output. Undo the rest: sh 11_CarPlay_60FPS/uninstall.sh"
    exit 1
fi
say "done. A REBOOT is needed: the CarPlay service loads the library at start-up."
say "after the reboot: connect the iPhone; pair with 05 (FULL_FRAME_RATE)"
say "undo: sh 11_CarPlay_60FPS/uninstall.sh"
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
