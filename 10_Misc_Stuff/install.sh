#!/bin/sh
# ============================================================================
# NAC UNCHAINED - 10 Misc Stuff - installer (version 5, 31.12.2026)
# Run as root ON THE NAC, from the copied NAC_UNCHAINED folder:
#     sh 10_Misc_Stuff/install.sh [--reset] [--no-reboot]
# Small things that belong to no other feature, each with its own switch in
# /opt/nac-unchained/features/10-misc-stuff/config:
#  - CARPLAY_TEXT: the title, artist and album of a CarPlay track on the
#    instrument cluster - one byte of /usr/bin/ExportController;
#  - CARPLAY_COVER: ... and its cover - one byte of /usr/bin/ExportProtocol;
#  - COVER_FRESH: the cover is the one of the track that plays, not the first
#    one since the phone was connected - one byte of /usr/lib/libiap.so;
#  - AA_TRACK_TEXT: Android Auto on an old instrument cluster, one that shows
#    only the cover: title, album and artist too - one byte of
#    /usr/bin/ExportProtocol. The source is then named "USB", on a new cluster
#    too;
#  - COVER_NO_LEAK: the file of a cover is closed after it has been read (stock:
#    never - it keeps up to 270 KB of memory until the next boot) - 20 bytes of
#    /usr/bin/ExportProtocol;
#  - NAVI_KEY: the "Navi" key opens Android Auto or CarPlay while one of them
#    runs; held for 2 seconds the NAC's own navigation - a small library in the
#    navigation (bin/libnacu10navi.so, through the shared LD_PRELOAD list) and
#    one byte of /usr/lib/ovip/Android/libAndroidAutoAppLogic.so;
#  - CAR_KEY: the key of the car menu, held for 2 seconds, turns the camera on
#    in a car with two of them, front and rear - a small library in the car menu
#    (bin/libnacu10car.so, through the same list), no stock file changes.
# Safe to run again (update / repair). Keeps your edited config unless --reset;
# one of an older version gets the new switches and keeps your values.
# Independent of every other NAC UNCHAINED feature, in any combination and
# order. The features 10-carplay-cluster-info and 12-carplay-cover, installed
# from the branch of pull request 10 for a try, change the same places: they
# are switched off and removed first, this feature takes their place.
# Needs a reboot at the end (--no-reboot: do not ask, used by install-all.sh).
# NACU_ROOT is only for tests on a PC (empty on the NAC).
# ============================================================================
R=${NACU_ROOT:-}
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/.." && pwd)
FEATS=$R/opt/nac-unchained/features
FEAT=$FEATS/10-misc-stuff
RESET=0; ASK=1
for a in "$@"; do
    case "$a" in
        --reset) RESET=1 ;;
        --no-reboot) ASK=0 ;;
    esac
done

say() { echo "[NAC UNCHAINED/10] $*"; }
die() { echo "[NAC UNCHAINED/10] ERROR: $*" >&2; exit 1; }
copy_in() {     # copy_in FILE NAME: FILE of the package -> NAME of the feature folder, without Windows line endings (they
                # break shell scripts): whole or not at all - a cut one would run at the next boot
    ci_to=${FEAT:?}/$2
    cp "$1" "$ci_to.new" && sed -i 's/\r$//' "$ci_to.new" && sed 's/\r$//' "$1" | cmp -s - "$ci_to.new" &&
        mv -f "$ci_to.new" "$ci_to" || { rm -f "$ci_to.new"; die "cannot copy $2 (no room in /opt?)"; }
}
copy_bin() {    # copy_bin NAME: a library of bin/ -> the feature folder, as it is: whole or not at all
    cb_to=${FEAT:?}/$1
    cp "$SRC/bin/$1" "$cb_to.new" && cmp -s "$SRC/bin/$1" "$cb_to.new" && chmod 644 "$cb_to.new" && mv -f "$cb_to.new" "$cb_to" ||
        { rm -f "$cb_to.new"; die "cannot copy $1 (no room in /opt?)"; }
}
new_config() {  # the config of this package with your values in it, for a config of another version: a switch that yours does
                # not have comes as the package has it
    sed 's/\r$//' "$SRC/payload/config" | while IFS= read -r nc_l; do
        case "$nc_l" in
            CONFIG_VERSION=*) ;;
            [A-Z]*=*) nc_v=$(sed 's/\r$//' "$FEAT/config" | grep "^${nc_l%%=*}=" | tail -n 1); nc_l=${nc_v:-$nc_l} ;;
        esac
        printf '%s\n' "$nc_l"
    done
}
replace_old() { # replace_old NAME: a feature of pull request 10 on this NAC: its own undo gives the stock bytes back, then it goes
    ro_d=$FEATS/$1
    [ -d "$ro_d" ] || return 0
    [ -f "$ro_d/feature-apply.sh" ] || die "$ro_d has no feature-apply.sh - remove that feature with its own uninstall.sh first; nothing installed"
    mount -o remount,rw / 2>/dev/null
    if touch "$ro_d/DISABLED" && sh "$ro_d/feature-apply.sh"; then
        rm -rf "${ro_d:?}"
        say "$1 (from pull request 10) removed: this feature takes its place"
    else
        rm -f "${ro_d:?}/DISABLED"
        die "$1 (from pull request 10) could not be undone - remove it with its own uninstall.sh first; nothing installed"
    fi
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
[ -f "$ROOT/_framework/install-framework.sh" ] && [ -f "$ROOT/_framework/preload-sync.sh" ] ||
    die "_framework/ (with preload-sync.sh) not found - copy the whole NAC_UNCHAINED folder"
# the libraries as built: FTP in ASCII mode breaks them, and a broken one would run in the NAC's navigation or car menu
LIBS="libnacu10navi.so libnacu10car.so"
for l in $LIBS; do
    [ -f "$SRC/bin/$l" ] && [ -f "$SRC/bin/$l.md5" ] || die "bin/$l or bin/$l.md5 not found - copy the whole NAC_UNCHAINED folder"
    [ "$(md5sum < "$SRC/bin/$l" | cut -c1-32)" = "$(cut -c1-32 < "$SRC/bin/$l.md5")" ] ||
        die "bin/$l is not as built - copy the folder again (FTP: binary mode). Nothing installed."
done

# which firmware this NAC runs: shown, and the yes asked (run by install-all.sh: only checked against
# the version that got the yes there) - _framework/fw-detect.sh. Nothing is written before this.
[ -f "$ROOT/_framework/fw-detect.sh" ] || die "_framework/fw-detect.sh not found - copy the whole current NAC_UNCHAINED folder"
. "$ROOT/_framework/fw-detect.sh"
fw_confirm 10 "$ROOT" 10 || exit 1

replace_old 10-carplay-cluster-info
replace_old 12-carplay-cover

sh "$ROOT/_framework/install-framework.sh" || die "framework install failed"

mkdir -p "$FEAT" || die "cannot make $FEAT"
for f in "$SRC"/payload/*; do
    n=$(basename "$f")
    if [ "$n" = config ] && [ -f "$FEAT/config" ] && [ "$RESET" = 0 ]; then
        if grep -q '^CONFIG_VERSION=5' "$FEAT/config"; then
            say "keeping your existing $FEAT/config (use --reset to overwrite)"; continue
        fi
        # (written, then made once more and compared: a full disk must not leave half of your settings)
        new_config > "$FEAT/config.new"
        new_config | cmp -s - "$FEAT/config.new" && grep -q '^CONFIG_VERSION=5' "$FEAT/config.new" && mv -f "$FEAT/config.new" "$FEAT/config" ||
            { rm -f "${FEAT:?}/config.new"; die "cannot update $FEAT/config (no room in /opt?) - your settings stay as they were"; }
        say "your $FEAT/config is from another version: updated, your values stay (use --reset to overwrite)"; continue
    fi
    copy_in "$f" "$n"
done
for l in $LIBS; do copy_bin "$l"; done
chmod 755 "$FEAT" "$FEAT/feature-apply.sh"
chmod 644 "$FEAT/config"            # the navigation and the car menu, which are not root, read it too
rm -f "$FEAT/DISABLED"
say "feature files copied to $FEAT"

sh "$FEAT/feature-apply.sh"; rc=$?
sync
sh "$FEAT/feature-apply.sh" --status

# 06 before its version 13 does not know libiap.so with our byte: it would switch the turns of CarPlay off
o=$FEATS/06-aa-cluster-map/feature-apply.sh
if [ -f "$o" ] && ! grep -q COVER_FRESH "$o"; then
    say "!! 06 on this NAC is an older one: install 06 from this folder too (sh install-all.sh 06),"
    say "!! or the turns of CarPlay on the instrument cluster go away while COVER_FRESH=1."
fi

if [ "$rc" != 0 ]; then
    say "!! NOT INSTALLED COMPLETELY - see the lines with !! above (that part stays stock)."
    say "!! Send this whole output. Undo the rest: sh 10_Misc_Stuff/uninstall.sh"
    exit 1
fi
say "done. It works after a REBOOT."
say "settings: $FEAT/config"
say "check: sh /opt/nac-unchained/features/10-misc-stuff/feature-apply.sh --status"
say "undo: sh 10_Misc_Stuff/uninstall.sh"
[ "$ASK" = 1 ] || exit 0
printf "[NAC UNCHAINED/10] Reboot the NAC now? [y/N] "
read -r a
# over telnet the answer may arrive as "y" + carriage return: anything that starts with y counts
# the NAC's reboot finds D-Bus only through this variable, and a shell that did not read /etc/profile has none
case "$a" in
    [yY]*) say "rebooting..."; sync
        DBUS_SYSTEM_BUS_ADDRESS=unix:path=/run/dbus/system_bus_socket reboot ||
            say "!! the NAC did not take the reboot. By hand: sync; systemctl --force reboot" ;;
esac
exit 0
