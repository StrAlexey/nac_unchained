#!/bin/sh
# ============================================================================
# NAC UNCHAINED - 08 Rear Camera Tweaks - check-clean.sh (version 1.4, 30.12.2026:
# the lists hold a sixth file of parkaid, for two cameras only: not looked at here;
# version 1.3, 29.12.2026:
# the five screens of the camera, the NAC's list of screens it prepares in advance;
# version 1.2, 23.12.2026: the firmwares 44.07.05.22 and 44.02.16.52 too;
# version 1.1, 18.12.2026:
# the firmware 44.06.44.22 too; version 1, 08.12.2026)
# READ-ONLY: does feature 08 (or its bench probe cam-try.sh) leave anything on
# this NAC? Run as root after uninstall.sh and a reboot (or any time - it only
# reports):
#     sh 08_Rear_Camera_Tweaks/check-clean.sh
# - files: our library in the shared LD_PRELOAD list of parkaid, the stock unit of
#   parkaid and what its drop-in folder holds, the stock unit of DriveApplication
#   and its restrict.conf (md5 against the 44.07.33.32 dump, the same in the other firmwares), our two units and
#   their links, the feature folder, the probe's drop-in in /run, any file with our
#   names in /bin /sbin /lib /usr /etc /opt /var /home/root; parkaid's five files
#   and the stock QMLs of the camera's five screens (md5, payload/stock.md5 of 44.07.33.32
#   or payload/stock-VERSION.md5 of the other firmwares - the list whose parkaid fits), the
#   NAC's list of screens it prepares in advance (md5, the same in all of them);
# - running now: our library in parkaid, LD_PRELOAD in its environment, our files
#   mounted over those QMLs and that list, /run/nacu08, systemd, our files in /tmp (RAM);
# - 08 changes no stock file and keeps no backups.
# Lines: OK / LEFT (a trace of 08) / INFO.
# Report: nacu-check8-<time>.txt next to this script.
# ============================================================================
HERE=$(cd "$(dirname "$0")" && pwd)
PKG=$(cd "$HERE/.." && pwd)        # the copied NAC_UNCHAINED folder (installers, tools, bench files - not on the NAC "for good")
STAMP=$(date +%Y%m%d-%H%M%S)
OUT=/tmp/nacu-check8-$STAMP.txt
SYSD=/etc/systemd/system
CAM=ovip-parking-aid.service
CAMUNIT_MD5=4c241055edd384905a62d98e41015d85        # stock, 44.07.33.32 dump (the same in the other firmwares)
DROPDIR=$SYSD/$CAM.d
APP=ovip-sys-veh-drive-app.service
APPUNIT_MD5=ca2b5cd9abbafcfafe6f0f63e0f4236e        # stock, 44.07.33.32 dump (the same in the other firmwares)
APPRESTRICT_MD5=1e354bcee91f54af4f0752919911aaae    # its stock restrict.conf
WANTS=$SYSD/oip-cpi-mandatory.target.wants
QDIR=/mnt/mmc_ovip/media/datastore/ui/HMIApplications/Vehicle/DriveHMILib/qml/DriveHMILib
QMLS="DRIVE_0158SkinLogic.qml DRIVE_0166SkinLogic.qml DRIVE_0167SkinLogic.qml DRIVE_3644SkinLogic.qml DRIVE_3783SkinLogic.qml"
AHEAD=/usr/share/ovip/ScreenManager/UIFWKCacheStrategy.txt     # the NAC's list of screens prepared in advance ...
AHEAD_MD5=b213a10df3c8a6932fa2baa00d554419                      # ... the same in every firmware 08 knows
PATHS=$AHEAD; for q in $QMLS; do PATHS="$PATHS $QDIR/$q"; done      # what 08 lays its files over for a boot
LISTS="stock.md5:44.07.33.32 stock-44.07.05.22.md5:44.07.05.22 stock-44.06.44.22.md5:44.06.44.22 stock-44.02.16.52.md5:44.02.16.52"    # payload/LIST:FIRMWARE
LEFT=0
ok()   { echo "  OK    $*"; }
left() { echo "  LEFT  $*"; LEFT=$((LEFT + 1)); }
info() { echo "  INFO  $*"; }
md5()  { { md5sum < "$1"; } 2>/dev/null | cut -c1-32; }
absent() {   # absent <path> <what it is>
    if [ -e "$1" ] || [ -L "$1" ]; then left "$1 is still there ($2)"; else ok "$1 absent ($2)"; fi
}
bound() {    # [mountinfo] -> those of PATHS that are mount points there, each with a space after it (nothing: none)
    awk -v p="$PATHS" 'BEGIN { n = split(p, a, " "); for (i = 1; i <= n; i++) w[a[i]] = 1 }
        ($5 in w) && !($5 in f) { f[$5] = 1; printf "%s ", $5 }' "${1:-/proc/self/mountinfo}" 2>/dev/null
}

[ "$(id -u)" = 0 ] || { echo "run as root"; exit 1; }
# payload/ of this folder may be packed into pack.bin: then it is opened into a folder in the RAM, which goes when this
# script ends (_framework/open.sh), and $SRC is that folder. Without pack.bin $SRC is this folder itself
SRC=$HERE
if [ -f "$HERE/pack.bin" ] && [ -f "$PKG/_framework/open.sh" ]; then
    . "$PKG/_framework/open.sh"
    nacu_open "$HERE" || echo "note: $NACU_OPEN_WHY"
fi
{
echo "NAC UNCHAINED / 08 - traces of feature 08 on this NAC, $(date '+%Y-%m-%d %H:%M:%S') (read-only)"
echo "== files"
SHARED=$DROPDIR/zz-nacu-preload.conf
if [ ! -e "$SHARED" ]; then
    ok "$SHARED absent (the shared LD_PRELOAD list: no feature preloads into parkaid)"
elif grep -q -e '08-rear-camera' -e 'libnacu08' "$SHARED"; then
    left "$SHARED still lists the library of 08 ($(grep '^Environment' "$SHARED")) - sh /opt/nac-unchained/preload-sync.sh writes it again"
else
    info "$SHARED is there without anything of 08 - the shared list of other features: $(sed -n 's/^Environment="LD_PRELOAD=\(.*\)"$/\1/p' "$SHARED")"
fi
if [ "$(md5 "$SYSD/$CAM")" = "$CAMUNIT_MD5" ]; then ok "$SYSD/$CAM = stock (08 never changes it)"
else info "$SYSD/$CAM differs from the 44.07.33.32 dump (the same in the other firmwares; 08 never changes it)"; fi
other=$(ls -A "$DROPDIR" 2>/dev/null | grep -v -e '^00-ovip-parking-aid-cgroup.conf$' -e '^zz-nacu-preload.conf$' | tr '\n' ' ')
if [ -z "$other" ]; then ok "$DROPDIR: nothing else in it but the stock 00-ovip-parking-aid-cgroup.conf (and the shared list reported above)"
else info "$DROPDIR holds more: $other- not from 08"; fi
if [ "$(md5 "$SYSD/$APP")" = "$APPUNIT_MD5" ] && [ "$(md5 "$SYSD/$APP.d/restrict.conf")" = "$APPRESTRICT_MD5" ]; then
    ok "$SYSD/$APP and its drop-in restrict.conf = stock (08 never changes them)"
else
    info "$SYSD/$APP or its restrict.conf differ from the 44.07.33.32 dump (the same in the other firmwares; 08 never changes them)"
fi
for u in nacu08-camera.service nacu08-guard.service; do
    absent $SYSD/$u "our unit"
    absent $WANTS/$u "the link that starts it"
done
absent /opt/nac-unchained/features/08-rear-camera "the feature folder"
absent /run/systemd/system/$CAM.d/zzz-nacu08-cam.conf "the drop-in of the bench probe cam-try.sh (gone with a reboot or its \"stop\")"
# (not the copied NAC_UNCHAINED folder this script runs from - it may lie in /var)
found=$(find /bin /sbin /lib /usr /etc /opt /var /home/root 2>/dev/null | grep -v "^$PKG/" |
        grep -E 'nacu08|08-rear-camera|nacu-check8' |
        grep -v -e "^$SYSD/nacu08-camera.service$" -e "^$SYSD/nacu08-guard.service$" \
                -e "^$WANTS/nacu08-camera.service$" -e "^$WANTS/nacu08-guard.service$" \
                -e '^/opt/nac-unchained/features/08-rear-camera')
if [ -z "$found" ]; then
    ok "no other file with our names in /bin /sbin /lib /usr /etc /opt /var /home/root"
else
    for f in $found; do left "a file with our name: $f"; done
fi
STOCKLIST=""; FWL=""; bads=""; nl=0
for l in $LISTS; do                # the list whose parkaid's five files fit this NAC
    [ -f "$SRC/payload/${l%%:*}" ] || continue
    nl=$((nl + 1))
    bad=""
    while read -r s f; do
        case "$f" in */libVP2.so) continue ;; /usr/*) ;; *) continue ;; esac      # (libVP2.so: for two cameras only; the others: the QMLs, below)
        [ "$(md5 "$f")" = "$s" ] || bad="$bad$f "
    done < "$SRC/payload/${l%%:*}"
    if [ -z "$bad" ]; then STOCKLIST=$SRC/payload/${l%%:*}; FWL=${l#*:}; break; fi
    bads="$bads ${l#*:}: $bad;"
done
b=$(bound)
if [ "$nl" = 0 ]; then
    info "payload/stock.md5 not found - parkaid's files and the stock QMLs not checked"
elif [ -z "$STOCKLIST" ]; then
    info "parkaid's files that differ from the dumps:$bads (08 never changes them)"
    info "the stock QMLs of the camera's screens not checked: parkaid is not that of a firmware 08 knows"
else
    ok "parkaid's five files = stock of $FWL (08 never changes them)"
    for q in $QMLS; do
        case " $b" in *" $QDIR/$q "*) info "$q is a mount point now - its stock file is checked after the reboot (see == running now)"; continue ;; esac
        if [ "$(md5 "$QDIR/$q")" = "$(awk -v q="$QDIR/$q" '$2 == q { print $1; exit }' "$STOCKLIST")" ]; then
            ok "$QDIR/$q = stock of $FWL (08 lays its QML over it for a boot only, never writes it)"
        else
            info "$QDIR/$q differs from the $FWL dump (08 never writes it)"
        fi
    done
fi
case " $b" in
    *" $AHEAD "*) info "$AHEAD is a mount point now - its stock file is checked after the reboot (see == running now)" ;;
    *)  if [ "$(md5 "$AHEAD")" = "$AHEAD_MD5" ]; then ok "$AHEAD = stock (08 lays its copy over it for a boot only, never writes it)"
        else info "$AHEAD differs from the dumps (08 never writes it)"; fi ;;
esac

echo "== running now"
p=$(systemctl show --no-pager -p MainPID $CAM 2>/dev/null | sed -n 's/^MainPID=//p')
if [ -z "$p" ] || [ "$p" = 0 ] || [ ! -d "/proc/$p" ]; then
    info "parkaid does not run now - its libraries not checked"
else
    if grep -q libnacu08cam "/proc/$p/maps" 2>/dev/null; then
        left "parkaid (pid $p) still has our library: $(grep -o -E '/[^ ]*libnacu08cam[^ ]*' "/proc/$p/maps" 2>/dev/null | sort -u | tr '\n' ' ')- gone after the reboot (without the switch it changes nothing)"
    else
        ok "parkaid (pid $p) has no library of 08"
    fi
    pre=$(tr '\0' '\n' < "/proc/$p/environ" 2>/dev/null | grep '^LD_PRELOAD=')
    if [ -z "$pre" ]; then
        ok "parkaid runs without LD_PRELOAD (our library takes it away when it loads, as in 02/04/06)"
    elif echo "$pre" | grep -q -e '08-rear-camera' -e 'libnacu08'; then
        left "parkaid still runs with $pre - gone after the reboot"
    else
        info "parkaid runs with $pre - other features, not 08"
    fi
fi
if [ -n "$b" ]; then
    left "our files (or the probe's) are mounted over: ${b}- gone after the reboot"
else
    ok "no QML of the camera's screens is a mount point, nor the NAC's list of screens it prepares in advance"
fi
a=$(systemctl show --no-pager -p MainPID $APP 2>/dev/null | sed -n 's/^MainPID=//p')
if [ -n "$a" ] && [ "$a" != 0 ] && [ -d "/proc/$a" ]; then
    if [ -n "$(bound "/proc/$a/mountinfo")" ]; then left "DriveApplication (pid $a) still sees our files (or the probe's) over the stock ones - gone after the reboot"
    else ok "DriveApplication (pid $a) sees the stock files"; fi
fi
absent /run/nacu08 "the mark of a boot with 08 (RAM, gone after a reboot)"
for u in nacu08-camera.service nacu08-guard.service; do
    s=$(systemctl show -p LoadState "$u" 2>/dev/null)
    case "$s" in
        *=loaded*) left "systemd still has $u loaded ($s) - gone after a reboot" ;;
        *) ok "systemd: $u not loaded (${s:-no answer})" ;;
    esac
done
t=$(ls /tmp 2>/dev/null | grep -E 'nacu08|nacu-check8' | grep -v "^${OUT##*/}$" | tr '\n' ' ')
[ -z "$t" ] || info "in /tmp (RAM, gone after a reboot): $t"

echo "== other NAC UNCHAINED features"
f=$(ls /opt/nac-unchained/features 2>/dev/null | tr '\n' ' ')
if [ -n "$f" ]; then
    info "installed: $f- the shared framework (/opt/nac-unchained, nac-unchained.service) stays for them"
elif [ -e $SYSD/nac-unchained.service ] || [ -e /opt/nac-unchained/boot-apply.sh ]; then
    left "no feature installed, but the shared framework is still there"
else
    ok "no feature installed and no framework"
fi

echo
if [ "$LEFT" = 0 ]; then echo "RESULT: no trace of feature 08 (it changes no stock file and keeps no backups)"
else echo "RESULT: $LEFT trace(s) of feature 08 - see the LEFT lines"; fi
} > "$OUT" 2>&1
cat "$OUT"
if cp "$OUT" "$HERE/" 2>/dev/null; then
    sync; echo "[NAC UNCHAINED/08] report saved next to this script: $HERE/${OUT##*/}"
else
    echo "[NAC UNCHAINED/08] report stays in $OUT"
fi
