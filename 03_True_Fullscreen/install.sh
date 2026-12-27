#!/bin/sh
# ============================================================================
# NAC UNCHAINED - 03 True fullscreen - installer (version 3.19)
# Run as root ON THE NAC, from the copied NAC_UNCHAINED folder:
#     sh 03_True_Fullscreen/install.sh [--reset] [--no-reboot]
# Safe to run again; upgrades versions 1 and 2 (their changes are undone) and
# replaces an older version of our side panel block with the current one.
# Independent of every other NAC UNCHAINED feature.
# Keeps your edited cfg/cfg720/config in /opt/nac-unchained/features/03-fullscreen
# unless they come from an older version (or you pass --reset).
# Needs a reboot at the end (--no-reboot: do not ask, used by install-all.sh).
# NACU_ROOT is only for tests on a PC (empty on the NAC).
# ============================================================================
R=${NACU_ROOT:-}
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/.." && pwd)
FEAT=$R/opt/nac-unchained/features/03-fullscreen
RESET=0; ASK=1
for a in "$@"; do
    case "$a" in
        --reset) RESET=1 ;;
        --no-reboot) ASK=0 ;;
    esac
done

say() { echo "[NAC UNCHAINED/03] $*"; }
die() { echo "[NAC UNCHAINED/03] ERROR: $*" >&2; exit 1; }

[ -n "$R" ] || [ "$(id -u)" = 0 ] || die "run as root"
# bin/ and payload/ of this folder may be packed into pack.bin (a file an owner may change or replace lies next to
# it): then they are opened into a folder in the RAM, which goes when this script ends (_framework/open.sh), and $SRC is
# that folder. Without pack.bin $SRC is this folder itself
SRC=$HERE
if [ -f "$HERE/pack.bin" ]; then
    [ -f "$ROOT/_framework/open.sh" ] || die "_framework/open.sh not found - copy the whole NAC_UNCHAINED folder"
    . "$ROOT/_framework/open.sh"
    nacu_open "$HERE" || die "$NACU_OPEN_WHY. Nothing installed."
fi
[ -f "$SRC/payload/feature-apply.sh" ] || die "payload/ not found next to install.sh"
[ -s "$SRC/bin/libnacu03cpvpu.so" ] || die "bin/libnacu03cpvpu.so not found next to install.sh - copy the whole NAC_UNCHAINED folder"
[ -f "$ROOT/_framework/install-framework.sh" ] || die "_framework/ not found - copy the whole NAC_UNCHAINED folder"
[ -f "$R/usr/bin/conn_AndroidAutoProjection.out" ] || die "Android Auto service not found on this NAC"

# which firmware this NAC runs: shown, and the yes asked (run by install-all.sh: only checked against
# the version that got the yes there) - _framework/fw-detect.sh. Nothing is written before this.
[ -f "$ROOT/_framework/fw-detect.sh" ] || die "_framework/fw-detect.sh not found - copy the whole current NAC_UNCHAINED folder"
. "$ROOT/_framework/fw-detect.sh"
fw_confirm 03 "$ROOT" 03 || exit 1

# from here on it writes: a dropped telnet or SSH link must not cut it in the middle (_framework/hold.sh)
nacu_show() { :; }
if [ -f "$ROOT/_framework/hold.sh" ]; then . "$ROOT/_framework/hold.sh"; nacu_hold 03-install; fi
sh "$ROOT/_framework/install-framework.sh" || die "framework install failed"

mkdir -p "$FEAT" || die "cannot make $FEAT"
for f in "$SRC"/payload/*; do
    n=$(basename "$f")
    if [ -f "$FEAT/$n" ] && [ "$RESET" = 0 ]; then
        case "$n" in
            config)
                if grep -q '^CONFIG_VERSION=3' "$FEAT/config"; then
                    say "keeping your existing $FEAT/config (use --reset to overwrite)"; continue
                fi
                say "your $FEAT/config is from an older version - replacing it" ;;
            cfg|cfg720)
                if grep -q '^readFromFile=true' "$FEAT/$n"; then
                    say "keeping your existing $FEAT/$n (use --reset to overwrite)"; continue
                fi
                say "your $FEAT/$n has no readFromFile=true - replacing it" ;;
        esac
    fi
    # into a file next to it, then swapped in: half a script must never run at the next boot
    # (compared: the NAC's sed does not report a write that failed on a full disk)
    to=${FEAT:?}/$n
    cp "$f" "$to.new" && sed -i 's/\r$//' "$to.new" && sed 's/\r$//' "$f" | cmp -s - "$to.new" && mv -f "$to.new" "$to" ||
        { rm -f "$to.new"; die "cannot copy $n (no room in /opt?)"; }
done
# the library for CARPLAY_BWB_OFF=1, byte for byte (the loop above takes carriage returns out: for texts only)
to=${FEAT:?}/libnacu03cpvpu.so
cp "$SRC/bin/libnacu03cpvpu.so" "$to.new" && cmp -s "$SRC/bin/libnacu03cpvpu.so" "$to.new" && chmod 644 "$to.new" && mv -f "$to.new" "$to" ||
    { rm -f "$to.new"; die "cannot copy libnacu03cpvpu.so (no room in /opt?)"; }
chmod 755 "$FEAT/feature-apply.sh" "$FEAT/projection-watch.sh"
rm -f "$FEAT/dlt-filter.txt" "$FEAT/dlt-filter-carplay.txt"     # the watcher of versions up to 3.8 read the DLT log
# a config kept from an older version has no line for a switch that came later: its default stands anyway - the line makes it visible.
# It goes in right after CONFIG_VERSION=3, above the lines of the user: the last of two lines counts, and one of theirs with a
# mistake in it (feature-apply.sh names it) must count as soon as it is put right
config_plus() { awk -v c="# $3" -v l="$1=$2" '{ sub(/\r$/, ""); print } !d && /^CONFIG_VERSION=3/ { print c; print l; d = 1 }' "$FEAT/config"; }      # (awk ends the last line too)
add_switch() {   # NAME DEFAULT COMMENT
    grep -q "^[[:space:]]*$1=" "$FEAT/config" && return
    if config_plus "$@" > "$FEAT/config.new" && config_plus "$@" | cmp -s - "$FEAT/config.new" && mv -f "$FEAT/config.new" "$FEAT/config"; then
        say "added $1=$2 to your $FEAT/config"
    else rm -f "$FEAT/config.new"; say "no room to add the line $1=$2 to your $FEAT/config - it works as if it were there"; fi
}
add_switch CARPLAY_FULLSCREEN 1 "CarPlay across the whole screen too (added by version 3.5); needs SIDEBARS=1"
add_switch AA_LOW_RES 0 "Android Auto: 1 = the phone draws 1280x480 instead of 1920x720, for a phone that lags (added by version 3.17)"
add_switch CARPLAY_LOW_RES 0 "CarPlay: 1 = the iPhone draws 1280x480 instead of 1920x720, for an iPhone that lags (added by version 3.17)"
add_switch CARPLAY_WIDTH 1920 "the CarPlay picture, 1920 or 1912 wide; 1912 only for a screen that shows it 8 pixels too far to the right (added by version 3.17)"
add_switch CARPLAY_BWB_OFF 0 "CarPlay: 1 = its video decoder without the BWB block of the video chip, for purple or green blocks over the map (added by version 3.18)"
rm -f "$FEAT/DISABLED"
say "feature files copied to $FEAT"

sh "$FEAT/feature-apply.sh"; rc=$?
systemctl daemon-reload
systemctl try-restart nacu-projection-watch.service 2>/dev/null   # a running watcher picks up the new script
sync
sh "$FEAT/feature-apply.sh" --status

if [ "$rc" != 0 ] && [ "$rc" != 3 ]; then     # 3: only something in the config is not used - said at the end
    say "!! NOT INSTALLED COMPLETELY - see the lines with !! above."
    say "!! What failed was left as it was; a reboot does not help it."
    say "!! Where it says \"reboot to apply\" above, that change takes effect only after a reboot."
    say "!! Send this whole output. Undo the rest: sh 03_True_Fullscreen/uninstall.sh"
    exit 1
fi
say "done. A REBOOT is needed: the patched programs and panels load at start-up."
say "after the reboot: connect Android Auto or the iPhone (CarPlay); screenshot: sh 03_True_Fullscreen/shot.sh"
say "undo: sh 03_True_Fullscreen/uninstall.sh"
if [ "$rc" = 3 ]; then
    say "!! 03 is installed and works, but something in your settings is not used - see the lines with !! above."
    say "!! Put it right in $FEAT/config, run"
    say "!!   sh $FEAT/feature-apply.sh"
    say "!! (it says what is still wrong), then reboot."
fi
nacu_show
[ "$ASK" = 1 ] || exit 0
printf "[NAC UNCHAINED/03] Reboot the NAC now? [y/N] "
read -r a
# over telnet the answer may arrive as "y" + carriage return: anything that starts with y counts
case "$a" in [yY]*) say "rebooting..."; sync
    # a session over SSH has no address of the system bus, and the NAC's reboot needs it
    DBUS_SYSTEM_BUS_ADDRESS=${DBUS_SYSTEM_BUS_ADDRESS:-unix:path=/run/dbus/system_bus_socket} reboot ||
        say "!! the NAC did not take the reboot - switch it off and on" ;;
esac
exit 0
