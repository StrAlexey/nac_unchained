#!/bin/sh
# ============================================================================
# NAC UNCHAINED - 11 Wireless CarPlay track - installer (version 1, 27.12)
# Run as root ON THE NAC, from the copied NAC_UNCHAINED folder:
#     sh 11_Wireless_CarPlay_Track/install.sh [--reset] [--no-reboot]
# The Music app and the instrument cluster show title, artist, album and cover of
# a wireless CarPlay session (feature 02), as with a cable. Only for firmware
# 44.06.44.22: on any other nothing is installed.
# No stock file is changed. Safe to run again (update / repair). Keeps your
# edited config unless --reset. Needs a reboot at the end (--no-reboot: do not
# ask, used by install-all.sh).
# NACU_ROOT is only for tests on a PC (empty on the NAC).
# ============================================================================
R=${NACU_ROOT:-}
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/.." && pwd)
FEAT=$R/opt/nac-unchained/features/11-cp-track
F02=$R/opt/nac-unchained/features/02-wireless-aa
RESET=0; ASK=1
for a in "$@"; do
    case "$a" in
        --reset) RESET=1 ;;
        --no-reboot) ASK=0 ;;
    esac
done

say() { echo "[NAC UNCHAINED/11] $*"; }
die() { echo "[NAC UNCHAINED/11] ERROR: $*" >&2; exit 1; }
copy_in() {     # copy_in FILE NAME: FILE of the package -> NAME of the feature folder, without Windows line endings:
                # whole or not at all - a cut one would run at the next boot
    ci_to=${FEAT:?}/$2
    cp "$1" "$ci_to.new" && sed -i 's/\r$//' "$ci_to.new" && sed 's/\r$//' "$1" | cmp -s - "$ci_to.new" &&
        mv -f "$ci_to.new" "$ci_to" || { rm -f "$ci_to.new"; die "cannot copy $2 (no room in /opt?)"; }
}
copy_bin() {    # copy_bin NAME: a library of bin/ -> the feature folder: whole or not at all
    cb_to=${FEAT:?}/$1
    cp "$HERE/bin/$1" "$cb_to.new" && cmp -s "$HERE/bin/$1" "$cb_to.new" && mv -f "$cb_to.new" "$cb_to" ||
        { rm -f "$cb_to.new"; die "cannot copy $1 (no room in /opt?)"; }
}

[ -n "$R" ] || [ "$(id -u)" = 0 ] || die "run as root"
for f in payload/feature-apply.sh payload/track-run.sh payload/nacu-cp-track.service payload/config bin/libnacu11trk.so bin/libnacu11trkp.so; do
    [ -f "$HERE/$f" ] || die "$f missing - copy the whole folder"
done
[ -f "$ROOT/_framework/install-framework.sh" ] && [ -f "$ROOT/_framework/fw-detect.sh" ] || die "_framework/ not found - copy the whole current NAC_UNCHAINED folder"
sh "$HERE/payload/track-run.sh" --known || die "the CarPlay receiver or ipod-player of this NAC is not that of firmware 44.06.44.22. Nothing installed."
# a 02 that already brings the track itself (a fork had it inside 02): two of them would step on each other
if [ -f "$F02/track-run.sh" ] && ! grep -q '^CP_TRACK=0' "$F02/config" 2>/dev/null; then
    die "the 02 on this NAC already shows the track. Set CP_TRACK=0 in $F02/config, run its feature-apply.sh, or install 02 of this package. Nothing installed."
fi

# which firmware this NAC runs: shown, and the yes asked - _framework/fw-detect.sh. Nothing is written before this.
. "$ROOT/_framework/fw-detect.sh"
fw_confirm 11 "$ROOT" 11 || exit 1

sh "$ROOT/_framework/install-framework.sh" || die "framework install failed"

mkdir -p "$FEAT" || die "cannot make $FEAT"
for f in "$HERE"/payload/*; do
    n=$(basename "$f")
    if [ "$n" = config ] && [ -f "$FEAT/config" ] && [ "$RESET" = 0 ]; then
        say "keeping your existing $FEAT/config (use --reset to overwrite)"; continue
    fi
    copy_in "$f" "$n"
done
for n in libnacu11trk.so libnacu11trkp.so; do copy_bin "$n"; done
chmod 755 "$FEAT" "$FEAT/feature-apply.sh" "$FEAT/track-run.sh" "$FEAT/libnacu11trk.so" "$FEAT/libnacu11trkp.so"
rm -f "$FEAT/DISABLED"
say "feature files copied to $FEAT"

sh "$FEAT/feature-apply.sh"; rc=$?
systemctl daemon-reload
sync
sh "$FEAT/feature-apply.sh" --status

if [ "$rc" != 0 ]; then
    say "!! NOT INSTALLED COMPLETELY - see the lines with !! above."
    say "!! Send this whole output. Undo: sh 11_Wireless_CarPlay_Track/uninstall.sh"
    exit 1
fi
say "done. It starts with the next REBOOT, once wireless CarPlay runs."
say "log: /tmp/nacu11-track.log; settings: $FEAT/config; undo: sh 11_Wireless_CarPlay_Track/uninstall.sh"
[ "$ASK" = 1 ] || exit 0
printf "[NAC UNCHAINED/11] Reboot the NAC now? [y/N] "
read -r a
# over telnet the answer may arrive as "y" + carriage return: anything that starts with y counts
case "$a" in [yY]*) say "rebooting..."; sync; reboot ;; esac
exit 0
