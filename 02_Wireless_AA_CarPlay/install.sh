#!/bin/sh
# ============================================================================
# NAC UNCHAINED - 02 Wireless Android Auto - installer (version 5, 28.12: also
# the track of a wireless CarPlay session - two libraries, track-run.sh and its
# service; version 4, 25.12: also nacu02-bus, which ends the stops of the Wi-Fi chip's bus; version 3, 22.12: every
# file is copied whole or not at all, compared; version 2, 22.11: an
# update over a running 02 puts new files in place and restarts the watcher;
# version 1, 21.11)
# Run as root ON THE NAC, from the copied NAC_UNCHAINED folder:
#     sh 02_Wireless_AA_CarPlay/install.sh [--reset] [--no-reboot]
# What it does: Android Auto without a cable, through the NAC's own Wi-Fi
# hotspot. Our transport (libnacu02wl.so, prototype 9 since 24.11: it can also
# take a phone that connects to it - real wireless Android Auto, tried with
# aabt-try.sh session; the watcher does not use that yet) is
# loaded into the Android Auto service: to the service it is one more phone
# on USB, whose bytes go over Wi-Fi to the real phone. A watcher service
# (nacu-wireless-aa.service) sees the phone come into the NAC's hotspot; the
# transport connects to it first, and only a phone that took the connection
# is handed to the Android Auto service (a laptop or another device in the
# hotspot never reaches it) - and asked for again while the service is still
# starting, so that the connection is never left unused; when the phone
# leaves the hotspot, the session ends at once, as with a pulled cable.
# Android Auto over a cable works as before.
# Needed on the phone: Android Auto developer settings -> "Start head unit
# server", and the NAC's hotspot saved as a Wi-Fi network (the phone joins it
# by itself). Needed on the NAC: its hotspot switched on (the NAC keeps that
# setting over a restart). Only 2.4 GHz: the NAC does not do 5 GHz.
# Safe to run again (update / repair). Keeps your edited config
# (/opt/nac-unchained/features/02-wireless-aa/config) unless --reset.
# Independent of every other NAC UNCHAINED feature, in any combination and
# order: with feature 04 (whose library goes into the same service) through
# the shared LD_PRELOAD list of the framework.
# Needs a reboot at the end (--no-reboot: do not ask, used by install-all.sh):
# the transport gets into the Android Auto service only when that service
# starts, and restarting it while Android Auto is on screen leaves the NAC
# side panels without buttons (bench 18.11 / 19.11).
# NACU_ROOT is only for tests on a PC (empty on the NAC).
# ============================================================================
R=${NACU_ROOT:-}
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/.." && pwd)
FEAT=$R/opt/nac-unchained/features/02-wireless-aa
RESET=0; ASK=1
for a in "$@"; do
    case "$a" in
        --reset) RESET=1 ;;
        --no-reboot) ASK=0 ;;
    esac
done

say() { echo "[NAC UNCHAINED/02] $*"; }
die() { echo "[NAC UNCHAINED/02] ERROR: $*" >&2; exit 1; }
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
[ -f "$SRC/payload/feature-apply.sh" ] && [ -f "$SRC/payload/wireless-aa-run.sh" ] || die "payload/ not found next to install.sh"
[ -f "$SRC/bin/libnacu02wl.so" ] || die "bin/libnacu02wl.so missing"
[ -f "$SRC/bin/libnacu02cpw.so" ] && [ -f "$SRC/bin/libnacu02dipo.so" ] || die "bin/libnacu02cpw.so or bin/libnacu02dipo.so missing (wireless CarPlay)"
[ -f "$SRC/payload/wireless-cp-run.sh" ] && [ -f "$SRC/payload/nacu-wireless-cp.service" ] || die "payload/wireless-cp-run.sh or payload/nacu-wireless-cp.service missing"
[ -f "$SRC/bin/nacu02-bus" ] && [ -f "$SRC/payload/nacu-wireless-bus.service" ] || die "bin/nacu02-bus or payload/nacu-wireless-bus.service missing"
[ -f "$SRC/bin/libnacu02trk.so" ] && [ -f "$SRC/bin/libnacu02trkp.so" ] && [ -f "$SRC/payload/track-run.sh" ] && [ -f "$SRC/payload/nacu-wireless-track.service" ] ||
    die "a file for the track of wireless CarPlay is missing (bin/libnacu02trk.so, bin/libnacu02trkp.so, payload/track-run.sh or payload/nacu-wireless-track.service)"
[ -f "$ROOT/_framework/install-framework.sh" ] && [ -f "$ROOT/_framework/preload-sync.sh" ] ||
    die "_framework/ (with preload-sync.sh) not found - copy the whole NAC_UNCHAINED folder"
[ -f "$R/usr/bin/conn_AndroidAutoProjection.out" ] && [ -f "$R/etc/systemd/system/oip-pi-androidauto.service" ] ||
    die "Android Auto service not found on this NAC"
# an older 04 (before 21.11) has a drop-in of its own: it would win over the shared list
if [ -e "$R/etc/systemd/system/oip-pi-androidauto.service.d/nacu04-frametap.conf" ]; then
    say "!! an older version of feature 04 is installed (its own drop-in nacu04-frametap.conf)."
    say "!! Update 04 first (uninstall + install of the new 04), then install 02 - nothing was changed."
    exit 1
fi

# which firmware this NAC runs: shown, and the yes asked (run by install-all.sh: only checked against
# the version that got the yes there) - _framework/fw-detect.sh. Nothing is written before this.
[ -f "$ROOT/_framework/fw-detect.sh" ] || die "_framework/fw-detect.sh not found - copy the whole current NAC_UNCHAINED folder"
. "$ROOT/_framework/fw-detect.sh"
fw_confirm 02 "$ROOT" 02 || exit 1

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
    # a new file put in place (not the old one overwritten): the running watcher keeps
    # reading its own copy until it is restarted below
    copy_in "$f" "$n"
done
copy_bin libnacu02wl.so
for n in libnacu02cpw.so libnacu02dipo.so; do     # wireless CarPlay: the media service and the CarPlay service load them
    copy_bin "$n"
done
for n in libnacu02trk.so libnacu02trkp.so; do     # the track of such a session: the CarPlay service and our own ipod-player load them
    copy_bin "$n"
done
copy_bin nacu02-bus                               # the Wi-Fi chip's bus: a program of its own
# the Android Auto service must read and map the transport
chmod 755 "$FEAT" "$FEAT/feature-apply.sh" "$FEAT/wireless-aa-run.sh" "$FEAT/libnacu02wl.so" \
    "$FEAT/wireless-cp-run.sh" "$FEAT/libnacu02cpw.so" "$FEAT/libnacu02dipo.so" "$FEAT/nacu02-bus" \
    "$FEAT/track-run.sh" "$FEAT/libnacu02trk.so" "$FEAT/libnacu02trkp.so"
rm -f "$FEAT/DISABLED"
say "feature files copied to $FEAT"

if [ -f "$R/run/systemd/system/oip-pi-androidauto.service.d/zz-nacu02-wl.conf" ]; then
    say "note: a test run of wl-try.sh is active - until the reboot (or wl-try.sh stop) its own transport is used"
fi
if [ -f "$R/run/systemd/system/mms.service.d/zz-nacu02-cpw.conf" ] || [ -f "$R/run/systemd/system/oip-pi-dipo.service.d/zz-nacu02-dipo.conf" ]; then
    say "note: a test run of cpw-try.sh is active - until the reboot (or cpw-try.sh stop) its own copies of the CarPlay libraries are used"
fi

sh "$FEAT/feature-apply.sh"; rc=$?
systemctl daemon-reload
sync
# an update: a watcher that already runs goes on with the new version at once (a running
# Android Auto session is not touched; the transport in the service changes only with a reboot)
if [ "$rc" = 0 ] && [ "$(systemctl is-active nacu-wireless-aa.service 2>/dev/null)" = active ]; then
    systemctl restart nacu-wireless-aa.service && say "the running watcher was restarted with the new version"
fi
if [ "$rc" = 0 ] && [ "$(systemctl is-active nacu-wireless-cp.service 2>/dev/null)" = active ]; then
    systemctl restart nacu-wireless-cp.service && say "the running CarPlay watcher was restarted with the new version"
fi
if [ "$rc" = 0 ] && [ "$(systemctl is-active nacu-wireless-bus.service 2>/dev/null)" = active ]; then
    systemctl restart nacu-wireless-bus.service && say "the running nacu02-bus was restarted with the new version"
fi
if [ "$rc" = 0 ] && [ "$(systemctl is-active nacu-wireless-track.service 2>/dev/null)" = active ]; then
    systemctl restart nacu-wireless-track.service && say "the running track service was restarted with the new version"
fi
sh "$FEAT/feature-apply.sh" --status

if [ "$rc" != 0 ]; then
    say "!! NOT INSTALLED COMPLETELY - see the lines with !! above."
    say "!! Send this whole output. Undo the rest: sh 02_Wireless_AA_CarPlay/uninstall.sh"
    exit 1
fi
say "done. A REBOOT is needed: the transport gets into the Android Auto service when it starts,"
say "and the CarPlay libraries into the media and CarPlay services (wireless CarPlay: CARPLAY in the config,"
say "its track and cover: CP_TRACK and CP_TRACK_COVER)."
say "after the reboot: the NAC's hotspot on, the phone joined to it with its head unit server running -"
say "Android Auto comes up by itself within seconds. Log: /tmp/nacu02-wireless-aa.log; settings: $FEAT/config"
say "undo: sh 02_Wireless_AA_CarPlay/uninstall.sh"
[ "$ASK" = 1 ] || exit 0
printf "[NAC UNCHAINED/02] Reboot the NAC now? [y/N] "
read -r a
# over telnet the answer may arrive as "y" + carriage return: anything that starts with y counts
# the NAC's reboot finds D-Bus only through this variable, and a shell that did not read /etc/profile has none
case "$a" in
    [yY]*) say "rebooting..."; sync
        DBUS_SYSTEM_BUS_ADDRESS=unix:path=/run/dbus/system_bus_socket reboot ||
            say "!! the NAC did not take the reboot. By hand: sync; systemctl --force reboot" ;;
esac
exit 0
