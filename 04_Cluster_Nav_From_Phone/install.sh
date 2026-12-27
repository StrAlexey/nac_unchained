#!/bin/sh
# ============================================================================
# NAC UNCHAINED - 04 Cluster navigation from the phone - installer (version 4,
# 22.12: every file is copied whole or not at all, compared; version 3,
# 21.11: the frame tap goes into the Android Auto service through the shared
# LD_PRELOAD list of the framework - it adds up with feature 02; an older 04
# is taken over: its own drop-in is removed. Version 2, 20.11: stops with
# "NOT INSTALLED COMPLETELY" if a part failed; map program v3.5)
# Run as root ON THE NAC, from the copied NAC_UNCHAINED folder:
#     sh 04_Cluster_Nav_From_Phone/install.sh [--reset] [--no-reboot]
# What it does: the Android Auto map goes on the instrument cluster while
# Android Auto is not on the main screen (radio, climate, the NAC menu ...).
# Safe to run again (update / repair). Keeps your edited config
# (/opt/nac-unchained/features/04-cluster-nav/config) unless --reset.
# Independent of every other NAC UNCHAINED feature, in any combination and
# order; with and without 03 (the program takes the Android Auto picture size
# from the video: 1920 wide with 03, 1280 without).
# Needs a reboot at the end (--no-reboot: do not ask, used by install-all.sh):
# the frame tap gets into the Android Auto service only when that service
# starts, and restarting it while Android Auto is on screen leaves the NAC
# side panels without buttons (bench 18.11 / 19.11).
# NACU_ROOT is only for tests on a PC (empty on the NAC).
# ============================================================================
R=${NACU_ROOT:-}
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/.." && pwd)
FEAT=$R/opt/nac-unchained/features/04-cluster-nav
RESET=0; ASK=1
for a in "$@"; do
    case "$a" in
        --reset) RESET=1 ;;
        --no-reboot) ASK=0 ;;
    esac
done

say() { echo "[NAC UNCHAINED/04] $*"; }
die() { echo "[NAC UNCHAINED/04] ERROR: $*" >&2; exit 1; }
copy_in() {     # copy_in FILE NAME: FILE of the package -> NAME of the feature folder, without Windows line endings (they
                # break shell scripts and units): whole or not at all - a cut one would run at the next boot
    ci_to=${FEAT:?}/$2
    cp "$1" "$ci_to.new" && sed -i 's/\r$//' "$ci_to.new" && sed 's/\r$//' "$1" | cmp -s - "$ci_to.new" &&
        mv -f "$ci_to.new" "$ci_to" || { rm -f "$ci_to.new"; die "cannot copy $2 (no room in /opt?)"; }
}
copy_bin() {    # copy_bin NAME: a program or a library of bin/ -> the feature folder: whole or not at all
    cb_to=${FEAT:?}/$1
    cp "$SRC/bin/$1" "$cb_to.new" && cmp -s "$SRC/bin/$1" "$cb_to.new" && mv -f "$cb_to.new" "$cb_to" ||
        { rm -f "$cb_to.new"; die "cannot copy $1 (no room in /opt?)"; }
}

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
[ -f "$SRC/bin/nacu-clusternav" ] && [ -f "$SRC/bin/libnacu04aa.so" ] || die "bin/nacu-clusternav or bin/libnacu04aa.so missing"
[ -f "$SRC/bin/libnacu04nomap.so" ] || die "bin/libnacu04nomap.so missing"
[ -f "$ROOT/_framework/install-framework.sh" ] && [ -f "$ROOT/_framework/preload-sync.sh" ] ||
    die "_framework/ (with preload-sync.sh) not found - copy the whole NAC_UNCHAINED folder"
[ -f "$R/usr/bin/conn_AndroidAutoProjection.out" ] && [ -f "$R/etc/systemd/system/oip-pi-androidauto.service" ] ||
    die "Android Auto service not found on this NAC"
# 04 and 06 are alternatives for the cluster (user's decision 21.11): both draw on it,
# so only one of them may be installed - the one exception to the independence rule
for f6 in "$R"/opt/nac-unchained/features/06-*; do
    [ -d "$f6" ] || continue
    say "!! feature 06 (${f6##*/}) is installed: 04 and 06 both draw on the cluster, only one of them can be installed."
    say "!! Uninstall 06 first if you want 04 instead - nothing was changed."
    exit 1
done

# which firmware this NAC runs: shown, and the yes asked (run by install-all.sh: only checked against
# the version that got the yes there) - _framework/fw-detect.sh. Nothing is written before this.
[ -f "$ROOT/_framework/fw-detect.sh" ] || die "_framework/fw-detect.sh not found - copy the whole current NAC_UNCHAINED folder"
. "$ROOT/_framework/fw-detect.sh"
fw_confirm 04 "$ROOT" 04 || exit 1

# from here on it writes: a dropped telnet or SSH link must not cut it in the middle (_framework/hold.sh)
nacu_show() { :; }
if [ -f "$ROOT/_framework/hold.sh" ]; then . "$ROOT/_framework/hold.sh"; nacu_hold 04-install; fi
sh "$ROOT/_framework/install-framework.sh" || die "framework install failed"

mkdir -p "$FEAT" || die "cannot make $FEAT"
for f in "$SRC"/payload/*; do
    n=$(basename "$f")
    if [ "$n" = config ] && [ -f "$FEAT/config" ] && [ "$RESET" = 0 ]; then
        if grep -q '^CONFIG_VERSION=1' "$FEAT/config"; then
            say "keeping your existing $FEAT/config (use --reset to overwrite)"; continue
        fi
        say "your $FEAT/config is from another version - replacing it"
    fi
    copy_in "$f" "$n"
done
for b in nacu-clusternav libnacu04aa.so libnacu04nomap.so; do
    copy_bin "$b"
done
# the Android Auto service (user conaap) must read the frame tap and the navigation
# (user stdOVIPuser) its hook; the program runs from here
chmod 755 "$FEAT" "$FEAT/feature-apply.sh" "$FEAT/clusternav-run.sh" "$FEAT/nacu-clusternav" "$FEAT/libnacu04aa.so" "$FEAT/libnacu04nomap.so"
rm -f "$FEAT/nacu04-frametap.conf"   # the template of the drop-in of versions 1-3 (feature-apply.sh removes that drop-in)
rm -f "$FEAT/DISABLED"
say "feature files copied to $FEAT"

if [ -f "$R/run/systemd/system/oip-pi-androidauto.service.d/nacu04-hook.conf" ]; then
    say "note: a test run of hookrun.sh is active - until the reboot (or hookrun.sh stop) its frame tap is used"
fi

sh "$FEAT/feature-apply.sh"; rc=$?
systemctl daemon-reload
sync
sh "$FEAT/feature-apply.sh" --status

if [ "$rc" != 0 ]; then
    say "!! NOT INSTALLED COMPLETELY - see the lines with !! above."
    say "!! Send this whole output. Undo the rest: sh 04_Cluster_Nav_From_Phone/uninstall.sh"
    exit 1
fi
say "done. A REBOOT is needed: the frame tap gets into the Android Auto service when it starts,"
say "and the hook (no \"Area not mapped\" over our map) into the navigation when it starts."
say "after the reboot: connect Android Auto, open a navigation app, then switch the NAC to radio:"
say "the map goes on the cluster. Log: /tmp/nacu-clusternav.log; settings: $FEAT/config"
say "undo: sh 04_Cluster_Nav_From_Phone/uninstall.sh"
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
