#!/bin/sh
# ============================================================================
# NAC UNCHAINED - 08 Rear Camera Tweaks - installer (version 5, 24.12.2026: not on a
# car with two cameras, front and rear; version 4, 23.12.2026:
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
#  - the camera on the whole wide screen (full=1): the main view 1539 points wide
#    instead of 819, with the sensor panel next to it - with our QML of the camera
#    screen (DRIVE_0158SkinLogic.qml) for that boot;
#  - about 25 frames a second on the whole screen (the stock view: 29.5 on its
#    small part of it).
# What it looks like is set by WORDS in the config
# (/opt/nac-unchained/features/08-rear-camera/config) - the words of the bench
# probe cam-try.sh; a change takes effect with the next reboot.
# How: our library is in parkaid's shared LD_PRELOAD list; at every boot our unit
# writes its switch (and lays our QML over the stock one for that boot) before
# parkaid starts - only when every check passes. Without the switch the library
# changes nothing. No stock file is ever written. Uninstalling and a reboot bring
# the NAC back to stock.
# Before it switches anything on, it checks the payload (MD5) and the stock files
# of this NAC (parkaid's five files, the camera screen's QML): they must be all of
# one known firmware - payload/stock.md5 (44.07.33.32) or payload/stock-VERSION.md5.
# That firmware's list and our QML made for its stock QML (DRIVE_0158SkinLogic.qml or
# DRIVE_0158SkinLogic-VERSION.qml) go to the feature folder as stock.md5 and
# DRIVE_0158SkinLogic.qml, with their MD5 in its payload.md5: the boot and
# feature-apply.sh check against them. After a firmware update parkaid is not the one
# of that list any more: 08 stays off until install.sh runs again.
# Cars with one rear camera only: with two, front and rear, the picture comes ready from a
# box outside the NAC (parkaid then runs with libVP2.so instead of libVP1.so) - nothing is
# installed there; where parkaid does not run just now, the guard finds it at the next boot.
# A guard switches 08 off by itself after 3 boots in a row that were not
# confirmed, or after 2 failures of parkaid / DriveApplication on one boot.
# Safe to run again (update / repair). Keeps your edited config unless --reset;
# clears the guard (a new try).
# Independent of every other NAC UNCHAINED feature, in any combination and order:
# only files with our own names are added (our part of the shared LD_PRELOAD list
# of parkaid, two units and their links in the stock oip-cpi-mandatory.target.wants,
# /opt/nac-unchained/features/08-rear-camera).
# Needs a reboot at the end (--no-reboot: do not ask, used by install-all.sh): our
# library gets into parkaid only when parkaid starts, our QML only at boot.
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
QPATH=/mnt/mmc_ovip/media/datastore/ui/HMIApplications/Vehicle/DriveHMILib/qml/DriveHMILib/DRIVE_0158SkinLogic.qml
TEXT="feature-apply.sh camera-boot.sh nacu08-camera.service nacu08-guard.service DRIVE_0158SkinLogic.qml stock.md5"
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
bound() { awk -v p="$QPATH" '$5 == p { f = 1 } END { exit !f }' "$R/proc/self/mountinfo" 2>/dev/null; }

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

# ---- 3. the NAC this feature was made for: parkaid's five files and the camera screen's
#      QML all of one firmware 08 knows (the first set that fits) ---------------------------
[ -f "$SYSD/ovip-parking-aid.service" ] || die "parkaid's unit (ovip-parking-aid.service) not found on this NAC"
[ -f "$SYSD/ovip-sys-veh-drive-app.service" ] || die "DriveApplication's unit (ovip-sys-veh-drive-app.service) not found on this NAC"
[ -d "$SYSD/oip-cpi-mandatory.target.wants" ] || die "$SYSD/oip-cpi-mandatory.target.wants not found on this NAC"
if bound; then
    [ -f "$R/run/nacu08/applied" ] ||
        die "the camera screen's QML ($QPATH) is a mount point, not of 08 - a bench probe? sh cam-try.sh stop (the camera off) or reboot. Nothing installed."
    say "08 is active on this boot: the camera screen's QML is ours until the reboot (the stock one was checked at boot)"
fi
# one rear camera or two, front and rear? parkaid, running since the boot, took libVP1.so or libVP2.so in
pk=$(systemctl show --no-pager -p MainPID ovip-parking-aid.service 2>/dev/null | sed -n 's/^MainPID=//p')
case "$pk" in ''|0|*[!0-9]*) pk="" ;; esac
if [ -n "$pk" ] && grep -q '/libVP2\.so' "$R/proc/$pk/maps" 2>/dev/null; then
    say "!! this car has two cameras, front and rear (parkaid runs with libVP2.so). Their picture comes ready from a"
    say "!! box outside the NAC; 08 works only with one rear camera. Nothing was installed."
    [ ! -e "$FEAT" ] || say "!! 08 is on this NAC already - remove it: sh 08_Rear_Camera_Tweaks/uninstall.sh"
    exit 1
fi
misses() {     # SUFFIX -> the files of this NAC that differ from the list payload/stock$SUFFIX.md5 (nothing: it fits)
    ms=""
    while read -r ms_s ms_f; do
        [ -n "$ms_f" ] || continue
        [ "$ms_f" = "$QPATH" ] && bound && continue     # ours over it on this boot: checked at boot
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
    die "parkaid's files and the camera screen's QML of this NAC are not those of a firmware 08 is made for (they differ from${why#;}) - nothing installed"
say "parkaid's five files and the camera screen's QML: those of firmware $FW - our QML for it"

# which firmware this NAC runs: shown, and the yes asked (run by install-all.sh: only checked against
# the version that got the yes there) - _framework/fw-detect.sh. Nothing is written before this.
[ -f "$ROOT/_framework/fw-detect.sh" ] || die "_framework/fw-detect.sh not found - copy the whole current NAC_UNCHAINED folder"
. "$ROOT/_framework/fw-detect.sh"
fw_confirm 08 "$ROOT" 08 || exit 1
# a NAC whose other files say another known version than parkaid's: not one firmware - nothing of 08 on it
case "$FW_VERSION" in
    unknown|"$FW") ;;
    *) die "parkaid and the camera screen's QML are those of firmware $FW, the other files of this NAC say $FW_VERSION - nothing installed" ;;
esac

# ---- 4. the framework and our files (never written into a file that may be in use:
#      a new file and mv - parkaid keeps the library it has, the boot's mount the QML) ---
# from here on it writes: a dropped telnet or SSH link must not cut it in the middle (_framework/hold.sh)
nacu_show() { :; }
if [ -f "$ROOT/_framework/hold.sh" ]; then . "$ROOT/_framework/hold.sh"; nacu_hold 08-install; fi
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
# the list and our QML of firmware $FW under the names the boot and feature-apply.sh read; payload.md5
# with their MD5 in the lines of those names (for 44.07.33.32 it stays the package's)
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
if [ -f "$FEAT/config" ] && [ "$RESET" = 0 ] && tr -d '\r' < "$FEAT/config" | grep -q '^CONFIG_VERSION=1$'; then
    say "keeping your existing $FEAT/config (use --reset to overwrite)"
else
    [ -f "$FEAT/config" ] && [ "$RESET" = 0 ] && say "your $FEAT/config is from another version - replacing it"
    copy_in "$PL/config" config
fi
cp "$SRC/bin/libnacu08cam.so" "$FEAT/libnacu08cam.so.nacu08-new" && mv -f "$FEAT/libnacu08cam.so.nacu08-new" "$FEAT/libnacu08cam.so" ||
    { rm -f "$FEAT/libnacu08cam.so.nacu08-new"; die "cannot copy libnacu08cam.so"; }
# parkaid (user stdOVIPuser) reads our library, DriveApplication our QML
chmod 755 "$FEAT" "$FEAT/state" "$FEAT/feature-apply.sh" "$FEAT/camera-boot.sh"
chmod 644 "$FEAT/libnacu08cam.so" "$FEAT/DRIVE_0158SkinLogic.qml" "$FEAT/config" "$FEAT/nacu08-camera.service" "$FEAT/nacu08-guard.service" \
    "$FEAT/stock.md5" "$FEAT/payload.md5"
# the copies, checked where they lie (the boot checks them the same way)
for f in $TEXT libnacu08cam.so; do
    [ "$(md5 "$FEAT/$f")" = "$(listed "$FEAT/payload.md5" "$f")" ] || die "$FEAT/$f is not as built after the copy (space on /opt?)"
done
rm -f "$FEAT/parkaid-verified"                         # parkaid's files checked again with this payload's list
rm -f "$FEAT/state/pending" "$FEAT/state/tripped"      # a new try, also after the guard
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
say "our QML of the camera screen over the stock one) before parkaid starts; nothing has changed before."
say "after the reboot: reverse gear - the rear camera on the whole screen (WORDS in the config)."
say "status: sh /opt/nac-unchained/features/$ID/feature-apply.sh --status"
say "Logs: /tmp/nacu08-boot.log (the boot and the guard), /tmp/nacu08-cam.log (the library); a line per boot: $FEAT/state/boots.log"
say "undo: sh 08_Rear_Camera_Tweaks/uninstall.sh"
nacu_show
[ "$ASK" = 1 ] || exit 0
printf "[NAC UNCHAINED/08] Reboot the NAC now? [y/N] "
read -r a
# over telnet the answer may arrive as "y" + carriage return: anything that starts with y counts
case "$a" in [yY]*) say "rebooting..."; sync
    # a session over SSH has no address of the system bus, and the NAC's reboot needs it
    DBUS_SYSTEM_BUS_ADDRESS=${DBUS_SYSTEM_BUS_ADDRESS:-unix:path=/run/dbus/system_bus_socket} reboot ||
        say "!! the NAC did not take the reboot - switch it off and on" ;;
esac
exit 0
