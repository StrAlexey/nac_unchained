#!/bin/sh
# ============================================================================
# NAC UNCHAINED - 08 Rear Camera Tweaks - installer (version 10, 31.12.2026: MENU in the
# config; a car with two cameras, front and rear, without being asked for, a screen that is
# not 1920 wide; version 9, 30.12.2026: says what
# CONTRAST=0 is, the package has 100 now; version 8, 30.12.2026: CONTRAST in the
# config; version 6, 29.12.2026: our QMLs of
# the screens of the automatic parking too, VIEW in the config; version 5, 24.12.2026: not
# on a car with two cameras, front and rear; version 4, 23.12.2026:
# the firmwares 44.07.05.22 and 44.02.16.52 too - two firmwares may share our QML;
# version 3, 22.12.2026: every
# file is copied whole or not at all, compared; version 2, 18.12.2026: the
# firmware 44.06.44.22 too; version 1, 08.12.2026)
# Run as root ON THE NAC, from the copied NAC_UNCHAINED folder:
#     sh 08_Rear_Camera_Tweaks/install.sh [--reset] [--no-reboot]
# What it does (firmware 44.07.33.32, 44.07.05.22, 44.06.44.22 or 44.02.16.52): the rear camera picture is drawn by our
# programs inside parkaid, the NAC's parking aid program that draws the camera
# screen:
#  - the views drawn at the size they are shown at, with a smooth (bilinear)
#    filter - no small picture stretched up;
#  - the camera on the whole wide screen (full=1): the main view 1240x720 points
#    instead of 819x624, the buttons of the views at its left, the sensor panel at its
#    right (MENU=bottom: 1539x624 over the factory bar) - with our QMLs of the five
#    screens that show the camera (DRIVE_0158SkinLogic.qml and the four of the
#    automatic parking) for that boot;
#  - about 25 frames a second on the whole screen (the stock view: 29.5 on its
#    small part of it).
# What it looks like is set by MENU, VIEW (wide or stretched), CONTRAST and WORDS in the config
# (/opt/nac-unchained/features/08-rear-camera/config) - the words of the bench
# probe cam-try.sh; a change takes effect with the next reboot.
# How: our library is in parkaid's shared LD_PRELOAD list; at every boot our unit
# writes its switch (and lays our QMLs over the stock ones for that boot) before
# parkaid starts - only when every check passes. Without the switch the library
# changes nothing. No stock file is ever written. Uninstalling and a reboot bring
# the NAC back to stock.
# Before it switches anything on, it checks the payload (MD5) and the stock files
# of this NAC (parkaid's five files, the QMLs of the camera's five screens): they must
# be all of one known firmware - payload/stock.md5 (44.07.33.32) or payload/stock-VERSION.md5.
# That firmware's list and our QML made for its stock QML of the camera (DRIVE_0158SkinLogic.qml
# or DRIVE_0158SkinLogic-VERSION.qml; the other four are the same in all of them) go to the
# feature folder as stock.md5 and
# DRIVE_0158SkinLogic.qml, with their MD5 in its payload.md5: the boot and
# feature-apply.sh check against them. After a firmware update parkaid is not the one
# of that list any more: 08 stays off until install.sh runs again.
# A car with two cameras, front and rear: the picture comes ready from a box outside the NAC
# (parkaid then runs with libVP2.so instead of libVP1.so), nothing more of it can be shown:
# it is stretched over the whole screen. Our library sees by itself which car it is; here only
# libVP2.so is compared with the list too. Nothing is left to do there with TWO_CAMERAS=0 in the
# config or on a screen that is not 1920 wide: then nothing is installed.
# A screen that is not 1920 wide (1280x720, 800x480) with one rear camera: the camera stays at
# its factory place, only sharper (camera-boot.sh adds full=0 there).
# A guard switches 08 off by itself after 3 boots in a row that were not
# confirmed, or after 2 failures of parkaid / DriveApplication on one boot.
# Safe to run again (update / repair). Keeps your edited config unless --reset (one of an
# earlier version gets the lines it has not: MENU and CONTRAST as in the package,
# VIEW=wide, the look it had, TWO_CAMERAS=1);
# clears the guard (a new try).
# Independent of every other NAC UNCHAINED feature, in any combination and order:
# only files with our own names are added (our part of the shared LD_PRELOAD list
# of parkaid, two units and their links in the stock oip-cpi-mandatory.target.wants,
# /opt/nac-unchained/features/08-rear-camera).
# Needs a reboot at the end (--no-reboot: do not ask, used by install-all.sh): our
# library gets into parkaid only when parkaid starts, our QMLs only at boot.
# NACU_ROOT / NACU_TMP are only for tests on a PC (empty on the NAC).
# ============================================================================
R=${NACU_ROOT:-}
T=${NACU_TMP:-/tmp}
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/.." && pwd)
ID=08-rear-camera
FEAT=$R/opt/nac-unchained/features/$ID
PL=$HERE/payload
SYSD=$R/etc/systemd/system
QDIR=/mnt/mmc_ovip/media/datastore/ui/HMIApplications/Vehicle/DriveHMILib/qml/DriveHMILib
QMLS="DRIVE_0158SkinLogic.qml DRIVE_0166SkinLogic.qml DRIVE_0167SkinLogic.qml DRIVE_3644SkinLogic.qml DRIVE_3783SkinLogic.qml"
TEXT="feature-apply.sh camera-boot.sh nacu08-camera.service nacu08-guard.service $QMLS stock.md5"
# the firmwares 08 knows: VERSION:LIST:QML, two suffixes - its list payload/stock$LIST.md5 and our QML for it,
# payload/DRIVE_0158SkinLogic$QML.qml (the first one is that of version 1 of 08, without suffixes; two firmwares
# with the same stock QML share ours)
SETS="44.07.33.32:: 44.07.05.22:-44.07.05.22: 44.06.44.22:-44.06.44.22:-44.06.44.22 44.02.16.52:-44.02.16.52:-44.06.44.22"
OTHER="DRIVE_0158SkinLogic-44.06.44.22.qml stock-44.07.05.22.md5 stock-44.06.44.22.md5 stock-44.02.16.52.md5"      # the files with a suffix
RESET=0; ASK=1
for a in "$@"; do
    case "$a" in
        --reset) RESET=1 ;;
        --no-reboot) ASK=0 ;;
    esac
done

say() { echo "[NAC UNCHAINED/08] $*"; }
die() { echo "[NAC UNCHAINED/08] ERROR: $*" >&2; exit 1; }
md5() { { md5sum < "$1"; } 2>/dev/null | cut -c1-32; }
md5t() { sed 's/\r$//' "$1" 2>/dev/null | md5sum | cut -c1-32; }     # a text file, without CR line ends
listed() { awk -v n="$2" '$2 == n { print $1; exit }' "$1" 2>/dev/null; }
mounted() { awk -v p="$1" '$5 == p { f = 1 } END { exit !f }' "$R/proc/self/mountinfo" 2>/dev/null; }     # PATH: a mount point now?
keeps() { [ -f "$FEAT/config" ] && [ "$RESET" = 0 ] && tr -d '\r' < "$FEAT/config" | grep -q '^CONFIG_VERSION=1$'; }      # the config that is there stays
two_of() { tr -d '\r" \t' < "$1" 2>/dev/null | sed -n 's/^TWO_CAMERAS=\([^#]*\).*/\1/p' | tail -n 1; }       # CONFIG -> its TWO_CAMERAS, nothing when it has none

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
PL=$SRC/payload
for f in $TEXT $OTHER config payload.md5; do
    [ -f "$PL/$f" ] || die "payload/$f not found next to install.sh - copy the whole folder"
done
[ -f "$SRC/bin/libnacu08cam.so" ] || die "bin/libnacu08cam.so missing"
[ -f "$ROOT/_framework/install-framework.sh" ] && [ -f "$ROOT/_framework/preload-sync.sh" ] ||
    die "_framework/ (with preload-sync.sh) not found - copy the whole NAC_UNCHAINED folder"
grep -q 'preload-order' "$ROOT/_framework/preload-sync.sh" ||
    die "_framework/preload-sync.sh is older than its version 2 - copy the whole current NAC_UNCHAINED folder"

# ---- 1. the payload as built (FTP in ASCII mode breaks binaries) --------------------
for f in $TEXT $OTHER config; do
    want=$(listed "$PL/payload.md5" "$f"); got=$(md5t "$PL/$f")
    [ -n "$want" ] && [ "$got" = "$want" ] ||
        die "payload/$f is not as built (MD5 $got, expected $want) - copy the folder again. Nothing installed."
done
want=$(listed "$PL/payload.md5" libnacu08cam.so); got=$(md5 "$SRC/bin/libnacu08cam.so")
[ -n "$want" ] && [ "$got" = "$want" ] ||
    die "bin/libnacu08cam.so is not as built (MD5 $got, expected $want) - copy the folder again (FTP: binary mode). Nothing installed."

# ---- 2. a bench probe of 08 that still runs would fight with the feature until the reboot
for td in "$R/run/systemd/system/ovip-parking-aid.service.d/zzz-nacu08-cam.conf" "$T/libnacu08cam.so" "$T/nacu08-qml"; do
    [ -e "$td" ] || continue
    say "!! the bench probe of 08 is running (${td##*/}) - stop it first (sh cam-try.sh stop, the camera off) or reboot the NAC. Nothing was changed."
    exit 1
done

# ---- 3. the NAC this feature was made for: parkaid's five files and the QMLs of the camera's
#      screens all of one firmware 08 knows (the first set that fits) ------------------------
[ -f "$SYSD/ovip-parking-aid.service" ] || die "parkaid's unit (ovip-parking-aid.service) not found on this NAC"
[ -f "$SYSD/ovip-sys-veh-drive-app.service" ] || die "DriveApplication's unit (ovip-sys-veh-drive-app.service) not found on this NAC"
[ -d "$SYSD/oip-cpi-mandatory.target.wants" ] || die "$SYSD/oip-cpi-mandatory.target.wants not found on this NAC"
m=""; for q in $QMLS; do if mounted "$QDIR/$q"; then m="$m $q"; fi; done
if [ -n "$m" ]; then
    [ -f "$R/run/nacu08/applied" ] ||
        die "the QMLs of the camera's screens (in $QDIR:$m) are mount points, not of 08 - a bench probe? sh cam-try.sh stop (the camera off) or reboot. Nothing installed."
    say "08 is active on this boot: the QMLs of the camera's screens are ours until the reboot (the stock ones were checked at boot)"
fi
# TWO_CAMERAS as it will be: 0 only when the config that stays says so (a line that is not there counts as 1)
TWO=1; if keeps && [ "$(two_of "$FEAT/config")" = 0 ]; then TWO=0; fi
CON_NEW=$(sed -n 's/^CONTRAST=\([0-9]*\)$/\1/p' "$PL/config")
MENU_NEW=$(sed -n 's/^MENU=\([a-z]*\)$/\1/p' "$PL/config")
# the width of this NAC's screen when it is one of its smaller ones, nothing for the one 1920 wide (as camera-boot.sh)
NARROW=$(cut -d, -f1 "$R/sys/class/graphics/fb0/virtual_size" 2>/dev/null)
case "$NARROW" in 800|1280) ;; *) NARROW="" ;; esac
# one rear camera or two, front and rear? parkaid, running since the boot, took libVP1.so or libVP2.so in
pk=$(systemctl show --no-pager -p MainPID ovip-parking-aid.service 2>/dev/null | sed -n 's/^MainPID=//p')
case "$pk" in ''|0|*[!0-9]*) pk="" ;; esac
VP2=0; if [ -n "$pk" ] && grep -q '/libVP2\.so' "$R/proc/$pk/maps" 2>/dev/null; then VP2=1; fi
if [ "$VP2" = 1 ] && { [ "$TWO" = 0 ] || [ -n "$NARROW" ]; }; then
    say "!! this car has two cameras, front and rear (parkaid runs with libVP2.so). Their picture comes ready from a"
    say "!! box outside the NAC: 08 can only stretch it over a screen 1920 wide."
    if [ "$TWO" = 0 ]; then
        say "!! Your config ($FEAT/config) has TWO_CAMERAS=0 - leave it as it is: nothing for 08 to do here."
        say "!! To have it stretched: TWO_CAMERAS=1 there and install.sh once more, or: sh 08_Rear_Camera_Tweaks/install.sh --reset"
    fi
    [ -z "$NARROW" ] || say "!! The screen of this NAC is $NARROW wide: nothing for 08 to do here."
    say "!! Nothing was installed."
    [ ! -e "$FEAT" ] || say "!! 08 is on this NAC already - to remove it: sh 08_Rear_Camera_Tweaks/uninstall.sh"
    exit 1
fi
[ "$VP2" = 0 ] || say "this car has two cameras, front and rear (parkaid runs with libVP2.so): their ready picture will be stretched over the wide screen"
[ -z "$NARROW" ] || say "the screen of this NAC is $NARROW wide, not 1920: the camera will stay at its factory place, only sharper"
misses() {     # SUFFIX -> the files of this NAC that differ from the list payload/stock$SUFFIX.md5 (nothing: it fits)
    ms=""
    while read -r ms_s ms_f; do
        [ -n "$ms_f" ] || continue
        case "$ms_f" in */libVP2.so) [ "$VP2" = 1 ] || continue ;; esac     # (parkaid's sixth file: for two cameras only)
        case "$ms_f" in "$QDIR"/*) mounted "$ms_f" && continue ;; esac      # ours over it on this boot: checked at boot
        [ "$(md5 "$R$ms_f")" = "$ms_s" ] || ms="$ms ${ms_f##*/}"
    done < "$PL/stock$1.md5"
    echo "$ms"
}
FW=""; LSFX=""; QSFX=""; why=""
for fs in $SETS; do
    fs_s=${fs#*:}                          # LIST:QML
    m=$(misses "${fs_s%%:*}")
    if [ -z "$m" ]; then FW=${fs%%:*}; LSFX=${fs_s%%:*}; QSFX=${fs_s#*:}; break; fi
    why="$why; ${fs%%:*}:$m"
done
[ -n "$FW" ] ||
    die "parkaid's files and the QMLs of the camera's screens of this NAC are not those of a firmware 08 is made for (they differ from${why#;}) - nothing installed"
say "parkaid's five files and the QMLs of the camera's screens: those of firmware $FW - our QMLs for it"

# which firmware this NAC runs: shown, and the yes asked (run by install-all.sh: only checked against
# the version that got the yes there) - _framework/fw-detect.sh. Nothing is written before this.
[ -f "$ROOT/_framework/fw-detect.sh" ] || die "_framework/fw-detect.sh not found - copy the whole current NAC_UNCHAINED folder"
. "$ROOT/_framework/fw-detect.sh"
fw_confirm 08 "$ROOT" 08 || exit 1
# a NAC whose other files say another known version than parkaid's: not one firmware - nothing of 08 on it
case "$FW_VERSION" in
    unknown|"$FW") ;;
    *) die "parkaid and the QMLs of the camera's screens are those of firmware $FW, the other files of this NAC say $FW_VERSION - nothing installed" ;;
esac

# ---- 4. the framework and our files (never written into a file that may be in use:
#      a new file and mv - parkaid keeps the library it has, the boot's mounts the QMLs) ---
sh "$ROOT/_framework/install-framework.sh" || die "framework install failed"
mkdir -p "$FEAT/state" || die "cannot make $FEAT"
# off from here until everything is copied and checked: if anything below fails, the
# framework's boot hook finds the feature DISABLED and switches nothing of it on
touch "$FEAT/DISABLED" || die "cannot write in $FEAT"
die() { echo "[NAC UNCHAINED/08] ERROR: $* - 08 stays switched off (DISABLED); run install.sh again or uninstall.sh" >&2; exit 1; }
copy_in() {     # copy_in FILE NAME: FILE of the package -> NAME of the feature folder, without Windows line endings: whole or not
                # at all (compared: the NAC's sed does not report a write that failed on a full disk)
    ci_to=${FEAT:?}/$2
    cp "$1" "$ci_to.nacu08-new" && sed -i 's/\r$//' "$ci_to.nacu08-new" && sed 's/\r$//' "$1" | cmp -s - "$ci_to.nacu08-new" &&
        mv -f "$ci_to.nacu08-new" "$ci_to" || { rm -f "$ci_to.nacu08-new"; die "cannot copy ${1##*/} (no room in /opt?)"; }
}
# the list and our QML of the camera of firmware $FW under the names the boot and feature-apply.sh read;
# payload.md5 with their MD5 in the lines of those names (for 44.07.33.32 it stays the package's)
for f in $TEXT; do
    case "$f" in
        DRIVE_0158SkinLogic.qml) src=DRIVE_0158SkinLogic$QSFX.qml ;;
        stock.md5) src=stock$LSFX.md5 ;;
        *) src=$f ;;
    esac
    copy_in "$PL/$src" "$f"
done
qs=$(listed "$PL/payload.md5" "DRIVE_0158SkinLogic$QSFX.qml"); ss=$(listed "$PL/payload.md5" "stock$LSFX.md5")
[ -n "$qs" ] && [ -n "$ss" ] || die "payload/payload.md5 does not list the files of firmware $FW"
tr -d '\r' < "$PL/payload.md5" | awk -v q="$qs" -v s="$ss" \
    '$2 == "DRIVE_0158SkinLogic.qml" { $1 = q } $2 == "stock.md5" { $1 = s } NF == 2 { print $1 "  " $2 }' \
    > "$FEAT/payload.md5.nacu08-new" && mv -f "$FEAT/payload.md5.nacu08-new" "$FEAT/payload.md5" ||
    { rm -f "$FEAT/payload.md5.nacu08-new"; die "cannot write payload.md5"; }
config_with() {     # MENU VIEW TWO CONTRAST: the config with the switches it has not after its CONFIG_VERSION line (MENU not
                    # empty: MENU=MENU; VIEW=1: VIEW=wide; TWO=1: TWO_CAMERAS=1; CONTRAST not empty: CONTRAST=CONTRAST).
                    # Without CR line ends (awk ends the last line too)
    awk -v menu="$1" -v view="$2" -v two="$3" -v con="$4" '{ sub(/\r$/, "") }
        { print }
        !d && /^CONFIG_VERSION=1$/ { d = 1
            if (menu != "") {
                print "# MENU (added by version 3.4 of 08): where the buttons of the views are: left = one below the other"
                print "# at the left edge, the picture as high as the screen; bottom = in the bar at the bottom, as before"
                print "MENU=" menu }
            if (view == 1) {
                print "# VIEW (added by version 3 of 08): wide = more of what is to the left and to the right is seen;"
                print "# stretched = the same as on the stock screen, stretched over the wide screen"
                print "VIEW=wide" }
            if (two == 1) {
                print "# TWO_CAMERAS (added by version 3.4 of 08): for a car with two cameras, front and rear;"
                print "# 1 = their picture is stretched over the wide screen, 0 = 08 leaves it as it is"
                print "TWO_CAMERAS=1" }
            if (con != "") {
                print "# CONTRAST (added by version 3.2 of 08): the contrast and the colours of the picture, 0 to 100;"
                print "# 0 = as the camera gives them; in the dark it gets weaker by itself"
                print "CONTRAST=" con } }' "$FEAT/config"
}
config_put() {      # MENU VIEW TWO CONTRAST: that config in the place of the one that is there, whole or not at all
    config_with "$@" > "$FEAT/config.nacu08-new" && config_with "$@" | cmp -s - "$FEAT/config.nacu08-new" && mv -f "$FEAT/config.nacu08-new" "$FEAT/config" ||
        { rm -f "$FEAT/config.nacu08-new"; return 1; }
}
if keeps; then
    say "keeping your existing $FEAT/config (use --reset to overwrite)"
    m=""; grep -q '^[[:space:]]*MENU[[:space:]]*=' "$FEAT/config" || m=${MENU_NEW:-left}
    v=""; grep -q '^[[:space:]]*VIEW[[:space:]]*=' "$FEAT/config" || v=1
    t=""; grep -q '^[[:space:]]*TWO_CAMERAS[[:space:]]*=' "$FEAT/config" || t=1
    c=""; grep -q '^[[:space:]]*CONTRAST[[:space:]]*=' "$FEAT/config" || c=${CON_NEW:-0}
    x=""; y=""                              # what is added; what it is
    [ -z "$m" ] || { x="MENU=$m"; y="the buttons of the camera's views one below the other at the left edge, no bar at the bottom (bottom = the bar as before)"; }
    [ -z "$v" ] || { x="$x${x:+, }VIEW=wide"; y="$y${y:+; }more to the left and to the right is seen (stretched is the other one)"; }
    [ -z "$t" ] || { x="$x${x:+, }TWO_CAMERAS=1"; y="$y${y:+; }a car with two cameras: their picture stretched (0 = left as it is)"; }
    [ -z "$c" ] || { x="$x${x:+, }CONTRAST=$c"; y="$y${y:+; }the contrast of the picture, 0 (as the camera gives it) to 100"; }
    if [ -n "$x" ]; then
        if config_put "$m" "$v" "$t" "$c"; then say "added $x to it: $y"
        else say "no room to add $x to it - a line that is not there counts as MENU=left, VIEW=wide, TWO_CAMERAS=1, CONTRAST=0"; fi
    fi
else
    [ -f "$FEAT/config" ] && [ "$RESET" = 0 ] && say "your $FEAT/config is from another version - replacing it"
    copy_in "$PL/config" config
fi
cp "$SRC/bin/libnacu08cam.so" "$FEAT/libnacu08cam.so.nacu08-new" && mv -f "$FEAT/libnacu08cam.so.nacu08-new" "$FEAT/libnacu08cam.so" ||
    { rm -f "$FEAT/libnacu08cam.so.nacu08-new"; die "cannot copy libnacu08cam.so"; }
# parkaid (user stdOVIPuser) reads our library, DriveApplication our QMLs
chmod 755 "$FEAT" "$FEAT/state" "$FEAT/feature-apply.sh" "$FEAT/camera-boot.sh"
chmod 644 "$FEAT/libnacu08cam.so" "$FEAT/config" "$FEAT/nacu08-camera.service" "$FEAT/nacu08-guard.service" \
    "$FEAT/stock.md5" "$FEAT/payload.md5"
for q in $QMLS; do chmod 644 "$FEAT/$q"; done
# the copies, checked where they lie (the boot checks them the same way)
for f in $TEXT libnacu08cam.so; do
    [ "$(md5 "$FEAT/$f")" = "$(listed "$FEAT/payload.md5" "$f")" ] || die "$FEAT/$f is not as built after the copy (space on /opt?)"
done
rm -f "$FEAT/parkaid-verified"                         # parkaid's files checked again with this payload's list
rm -f "$FEAT/state/pending" "$FEAT/state/tripped" "$FEAT/state/forced"     # a new try, also after the guard
sync
say "feature files copied to $FEAT"

# ---- 5. switched on: our units start at the next boot ----------------------------
rm -f "$FEAT/DISABLED"
sh "$FEAT/feature-apply.sh"; rc=$?
systemctl daemon-reload
sync
sh "$FEAT/feature-apply.sh" --status

if [ "$rc" != 0 ]; then
    say "!! NOT INSTALLED COMPLETELY - see the lines with !! above."
    say "!! Send this whole output. Undo the rest: sh 08_Rear_Camera_Tweaks/uninstall.sh"
    exit 1
fi
say "done. A REBOOT is needed: at the next boot our unit switches our library in parkaid on (and lays"
say "our QMLs of the camera's screens over the stock ones) before parkaid starts; nothing has changed before."
if [ "$VP2" = 1 ]; then
    say "after the reboot: reverse gear - the picture of the two cameras stretched over the wide screen (its look: MENU and CONTRAST in the config)."
    say "08 has not been in a car with two cameras yet. If the screen freezes with the camera on, hold the volume knob until"
    say "the NAC restarts: after the second such restart in a row 08 switches itself off, and the camera is the factory one."
elif [ -n "$NARROW" ]; then say "after the reboot: reverse gear - the rear camera at its factory place, sharper (its contrast: CONTRAST in the config)."
else say "after the reboot: reverse gear - the rear camera on the whole screen (its look: MENU, VIEW and CONTRAST in the config)."; fi
say "status: sh /opt/nac-unchained/features/$ID/feature-apply.sh --status"
say "Logs: /tmp/nacu08-boot.log (the boot and the guard), /tmp/nacu08-cam.log (the library); a line per boot: $FEAT/state/boots.log"
say "undo: sh 08_Rear_Camera_Tweaks/uninstall.sh"
[ "$ASK" = 1 ] || exit 0
printf "[NAC UNCHAINED/08] Reboot the NAC now? [y/N] "
read -r a
# over telnet the answer may arrive as "y" + carriage return: anything that starts with y counts
# the NAC's reboot finds D-Bus only through this variable, and a shell that did not read /etc/profile has none
case "$a" in
    [yY]*) say "rebooting..."; sync
        DBUS_SYSTEM_BUS_ADDRESS=unix:path=/run/dbus/system_bus_socket reboot ||
            say "!! the NAC did not take the reboot. By hand: sync; systemctl --force reboot" ;;
esac
exit 0
