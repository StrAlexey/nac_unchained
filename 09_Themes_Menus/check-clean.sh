#!/bin/sh
# ============================================================================
# NAC UNCHAINED - 09 Themes Menus - check-clean.sh (version 2.3, 23.12:
# the stock theme modules of firmware 44.07.05.22 and 44.02.16.52 count too;
# version 2.2, 18.12: the stock
# theme module of firmware 44.06.44.22 counts as stock too; version 2.1, 15.12: the words
# for the mounts of 09 version 1.0.2; version 2, 07.12: in the
# style of the other features - OK / LEFT / INFO lines and a report file; also
# the probe kits of 01.12 (their folders and logs) and every process with a file
# of 09; version 1, 01.12)
# READ-ONLY: does feature 09 (or one of its bench probes of 01.12) leave
# anything on this NAC? Run as root after uninstall.sh and a reboot (or any
# time - it only reports):
#     sh 09_Themes_Menus/check-clean.sh
# - files: our two units and their links in the stock focussed.target.wants,
#   the feature folder (the copy of the stock theme module, the pictures of
#   themes 7 and 8), the folders of the probe kits and their logs
#   (/var/temp/NAC_UNCHAINED/09-themes-try - try09.sh remove keeps them), any
#   file with our names in /bin /sbin /lib /usr /etc /opt /var /home/root; the
#   stock theme module, theme menu and BLUE pictures (md5 against the
#   44.07.33.32 dump - the menu and pictures are the same in the
#   other firmwares, their modules are listed too - when nothing of ours lies over them) and no ambiance_7/8
#   in the Pixel picture folder;
# - running now: our mounts (the theme module, the theme menu, the Pixel
#   picture folder and the stock pictures bound inside it, the private views
#   /run/nacu09/orig-images and our-images), /run/nacu09, processes with a
#   file of 09 loaded, systemd, our files in /tmp (RAM).
# - 09 changes no stock file and keeps no backups: it only lays its files over
#   the stock ones at boot, for that boot.
# Lines: OK / LEFT (a trace of 09) / INFO. Exit code: 0 no trace, 1 traces.
# Report: nacu-check9-<time>.txt next to this script.
# NACU_ROOT / NACU_TMP are only for tests on a PC (empty on the NAC).
# ============================================================================
R=${NACU_ROOT:-}
TMPD=${NACU_TMP:-/tmp}
HERE=$(cd "$(dirname "$0")" && pwd)
PKG=$(cd "$HERE/.." && pwd)        # the copied NAC_UNCHAINED folder (installers, tools - not on the NAC "for good")
STAMP=$(date +%Y%m%d-%H%M%S)
OUT=$TMPD/nacu-check9-$STAMP.txt
ID=09-themes-menus
FEAT=$R/opt/nac-unchained/features/$ID
TRY1=$R/opt/nac-unchained/features/09-themes-try    # the probe kit 1 (01.12)
TRY2=$R/opt/nac-unchained/features/00-themes-try    # the probe kit 2 (01.12)
TRYLOG=$R/var/temp/NAC_UNCHAINED/09-themes-try      # the logs of both probe kits (try09.sh remove keeps them)
SYSD=$R/etc/systemd/system
WANTS=$SYSD/focussed.target.wants
PLUGIN=$R/usr/lib/ovip/Universes/libUniversePlugin_Pixel.so
PLUGIN_MD5S="3f5404816d6212feae1694c4e34fece7 9691ffa88bb2343aa2272bb77d57b593 ae9e2a9702b819637b223ae409eb3d80 a362838191634f52abeafae20d39b31e"   # stock, 44.07.33.32, 44.06.44.22, 44.07.05.22, 44.02.16.52
QML=$R/mnt/mmc_ovip/media/datastore/ui/HMIApplications/Settings/qml/SettingsHMILib/SETTINGS_0013SkinLogic.qml
QML_MD5=09105e717d9c518b3ca3a6b678200c4c           # stock, 44.07.33.32 dump
IMAGES=$R/mnt/mmc_ovip/media/datastore/ui/HMIResources/Universes/Pixel_hd/assets/images
BLUE_MD5=a595d87b6a197fa2c4b9e2cad4a5831c          # its stock ambiance_1/FOND_trame_whd.png (the BLUE background)
LEFT=0
ok()   { echo "  OK    $*"; }
left() { echo "  LEFT  $*"; LEFT=$((LEFT + 1)); }
info() { echo "  INFO  $*"; }
md5()  { md5sum "$1" 2>/dev/null | cut -c1-32; }
absent() {   # absent <path> <what it is>
    if [ -e "$1" ] || [ -L "$1" ]; then left "$1 is still there ($2)"; else ok "$1 absent ($2)"; fi
}
ours() { grep -E 'nacu09|libUniversePlugin_Pixel|SETTINGS_0013SkinLogic|Pixel_hd/assets/images|libHMIMasterLib|libSettingsAppLogic' "$R/proc/mounts" 2>/dev/null; }

[ -n "$R" ] || [ "$(id -u)" = 0 ] || { echo "run as root"; exit 1; }
{
echo "NAC UNCHAINED / 09 - traces of feature 09 on this NAC, $(date '+%Y-%m-%d %H:%M:%S') (read-only)"
echo "== files"
for u in nacu09-themes.service nacu09-confirm.service; do
    absent "$SYSD/$u" "our unit"
    absent "$WANTS/$u" "the link that starts it"
done
absent "$FEAT" "the feature folder: the copy of the stock theme module, the pictures of themes 7 and 8"
absent "$TRY1" "the folder of the probe kit 1"
absent "$TRY2" "the folder of the probe kit 2"
absent "$TRYLOG" "the logs of the probe kits - try09.sh remove keeps them"
# (not the copied NAC_UNCHAINED folder this script runs from - it may lie in /var;
# the logs of the probe kits are looked at above, wherever this script runs from)
found=$(find "$R/bin" "$R/sbin" "$R/lib" "$R/usr" "$R/etc" "$R/opt" "$R/var" "$R/home/root" 2>/dev/null | grep -v "^$PKG/" |
        grep -E 'nacu09|09-themes-menus|themes-try|nacu-check9' |
        grep -v -e "^$SYSD/nacu09-themes.service$" -e "^$SYSD/nacu09-confirm.service$" \
                -e "^$WANTS/nacu09-themes.service$" -e "^$WANTS/nacu09-confirm.service$" \
                -e "^$FEAT" -e "^$TRY1" -e "^$TRY2" -e "^$TRYLOG")
if [ -z "$found" ]; then
    ok "no other file with our names in /bin /sbin /lib /usr /etc /opt /var /home/root"
else
    for f in $found; do left "a file with our name: $f"; done
fi
if [ -n "$(ours)" ]; then
    info "the stock theme files are not looked at now: mounts of ours lie over them (see == running now; gone after a reboot)"
else
    case " $PLUGIN_MD5S " in
        *" $(md5 "$PLUGIN") "*) ok "$PLUGIN = stock (09 never writes it)" ;;
        *) info "$PLUGIN is not the stock one of 44.07.33.32, 44.07.05.22, 44.06.44.22 or 44.02.16.52 (09 never writes it)" ;;
    esac
    if [ "$(md5 "$QML")" = "$QML_MD5" ]; then ok "$QML = stock (09 never writes it)"
    else info "$QML differs from the 44.07.33.32 dump (09 never writes it)"; fi
    if [ "$(md5 "$IMAGES/ambiance_1/FOND_trame_whd.png")" = "$BLUE_MD5" ]; then ok "the Pixel pictures = stock (the BLUE background checked; 09 never writes them)"
    else info "the Pixel picture ambiance_1/FOND_trame_whd.png differs from the 44.07.33.32 dump (09 never writes it)"; fi
    if [ -e "$IMAGES/ambiance_7" ] || [ -e "$IMAGES/ambiance_8" ]; then info "the Pixel picture folder $IMAGES has ambiance_7/8 - not stock (09 never writes there)"
    else ok "no ambiance_7/8 in the Pixel picture folder (stock)"; fi
fi

echo "== running now"
m=$(ours)
if [ -z "$m" ]; then
    ok "no mounts of ours (theme module, theme menu, Pixel picture folder and the stock pictures inside it, /run/nacu09/orig-images and our-images)"
else
    left "$(echo "$m" | grep -c .) mount(s) of ours - gone after a reboot:"
    echo "$m" | sed 's/^/          /'
fi
absent "$R/run/nacu09" "the private views of the pictures - gone after a reboot"
pp=""
for d in "$R"/proc/[0-9]*; do
    grep -q -e "$ID" -e nacu09 "$d/maps" 2>/dev/null && pp="$pp ${d##*/}"
done
if [ -z "$pp" ]; then ok "no process has a file of 09 loaded (the wrapper's copy of the stock module)"
else left "processes with a file of 09 loaded (pid$pp) - gone after a reboot"; fi
for u in nacu09-themes.service nacu09-confirm.service; do
    s=$(systemctl show -p LoadState "$u" 2>/dev/null)
    case "$s" in
        *=loaded*) left "systemd still has $u loaded ($s) - gone after a reboot" ;;
        *) ok "systemd: $u not loaded (${s:-no answer})" ;;
    esac
done
t=$(ls "$TMPD" 2>/dev/null | grep -E 'nacu09|nacu-check9' | grep -v "^${OUT##*/}$" | tr '\n' ' ')
[ -z "$t" ] || info "in /tmp (RAM, gone after a reboot): $t"

echo "== other NAC UNCHAINED features"
f=$(ls "$R/opt/nac-unchained/features" 2>/dev/null | tr '\n' ' ')
if [ -n "$f" ]; then
    info "installed: $f- the shared framework (/opt/nac-unchained, nac-unchained.service) stays for them"
elif [ -e "$SYSD/nac-unchained.service" ] || [ -e "$R/opt/nac-unchained/boot-apply.sh" ]; then
    left "no feature installed, but the shared framework is still there"
else
    ok "no feature installed and no framework"
fi

echo
if [ "$LEFT" = 0 ]; then echo "RESULT: no trace of feature 09 (it changes no stock file and keeps no backups)"
else echo "RESULT: $LEFT trace(s) of feature 09 - see the LEFT lines"; fi
} > "$OUT" 2>&1
cat "$OUT"
if cp "$OUT" "$HERE/" 2>/dev/null; then
    sync; echo "[NAC UNCHAINED/09] report saved next to this script: $HERE/${OUT##*/}"
else
    echo "[NAC UNCHAINED/09] report stays in $OUT"
fi
[ "$LEFT" = 0 ]
