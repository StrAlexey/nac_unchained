#!/bin/sh
# ============================================================================
# NAC UNCHAINED - 04 Cluster navigation from the phone - check-clean.sh
# (version 3, 21.11: + the shared LD_PRELOAD list - libraries of OTHER
# features in it or in the Android Auto service are not traces of 04;
# version 2, 20.11: + the navigation hook)
# READ-ONLY: does feature 04 (or a test run of hookrun.sh / run-clusternav.sh)
# leave anything on this NAC? Run as root after uninstall.sh and a reboot (or
# any time - it only reports):
#     sh 04_Cluster_Nav_From_Phone/check-clean.sh
# - files: our library in the shared LD_PRELOAD list of the Android Auto
#   service, the drop-in of older 04 versions, the stock unit of that
#   service and its stock restrict.conf (md5 against the 44.07.33.32 dump, the same in 44.06.44.22; the
#   drop-in folder holds only restrict.conf), our unit and its link, the
#   feature folder, our drop-in for the navigation (the stock navapp.service
#   and its two stock drop-ins: md5), test drop-ins of hookrun.sh and
#   try-nomap.sh in /run, any file with our
#   names in /bin /sbin /lib /usr /etc /opt /var /home/root;
# - running now: the map program, the frame tap and the test libraries in the
#   Android Auto service, LD_PRELOAD in its environment, the hook in the
#   navigation, systemd, our files in /tmp (RAM);
# - 04 changes no stock file and keeps no backups.
# Lines: OK / LEFT (a trace of 04) / INFO.
# Report: nacu-check4-<time>.txt next to this script.
# ============================================================================
HERE=$(cd "$(dirname "$0")" && pwd)
PKG=$(cd "$HERE/.." && pwd)        # the copied NAC_UNCHAINED folder (installers, tools - not on the NAC "for good")
STAMP=$(date +%Y%m%d-%H%M%S)
OUT=/tmp/nacu-check4-$STAMP.txt
SYSD=/etc/systemd/system
AAUNIT=$SYSD/oip-pi-androidauto.service
AAUNIT_MD5=f511829d2313a4e804b60b4d29ea5801         # stock, 44.07.33.32 dump
DROPDIR=$SYSD/oip-pi-androidauto.service.d
RESTRICT_MD5=9b51fb95f4f6c95beaf5f8abedbd81a7       # its stock restrict.conf
NAVUNIT=$SYSD/navapp.service
NAVUNIT_MD5=0a3080e0526bf4e66d3b1e73592051c6        # stock, 44.07.33.32 dump
NAVDROPDIR=$SYSD/navapp.service.d
NAVPATCH_MD5=374f690232230d62c0ddb9a58ea4b8b6       # its stock navapp-patch.conf
NAVRESTRICT_MD5=64759ca025190850c197c2b502100b7d    # its stock restrict.conf
LEFT=0
ok()   { echo "  OK    $*"; }
left() { echo "  LEFT  $*"; LEFT=$((LEFT + 1)); }
info() { echo "  INFO  $*"; }
md5()  { md5sum "$1" 2>/dev/null | cut -c1-32; }
absent() {   # absent <path> <what it is>
    if [ -e "$1" ] || [ -L "$1" ]; then left "$1 is still there ($2)"; else ok "$1 absent ($2)"; fi
}

[ "$(id -u)" = 0 ] || { echo "run as root"; exit 1; }
{
echo "NAC UNCHAINED / 04 - traces of feature 04 on this NAC, $(date '+%Y-%m-%d %H:%M:%S') (read-only)"
echo "== files"
absent $DROPDIR/nacu04-frametap.conf "the drop-in of 04 versions 1-3: the frame tap for the Android Auto service"
SHARED=$DROPDIR/zz-nacu-preload.conf
if [ ! -e "$SHARED" ]; then
    ok "$SHARED absent (the shared LD_PRELOAD list: no feature preloads into the Android Auto service)"
elif grep -q -e '04-cluster-nav' -e 'libnacu04' "$SHARED"; then
    left "$SHARED still lists the frame tap of 04 ($(grep '^Environment' "$SHARED")) - sh /opt/nac-unchained/preload-sync.sh writes it again"
else
    info "$SHARED is there without anything of 04 - the shared list of other features: $(sed -n 's/^Environment="LD_PRELOAD=\(.*\)"$/\1/p' "$SHARED")"
fi
if [ "$(md5 "$AAUNIT")" = "$AAUNIT_MD5" ]; then ok "$AAUNIT = stock (04 never changes it)"
else info "$AAUNIT differs from the 44.07.33.32 dump (04 never changes it)"; fi
if [ "$(md5 "$DROPDIR/restrict.conf")" = "$RESTRICT_MD5" ]; then ok "$DROPDIR/restrict.conf = stock (04 never changes it)"
else info "$DROPDIR/restrict.conf differs from the 44.07.33.32 dump or is missing (04 never changes it)"; fi
other=$(ls -A "$DROPDIR" 2>/dev/null | grep -v -e '^restrict.conf$' -e '^nacu04-frametap.conf$' -e '^zz-nacu-preload.conf$' | tr '\n' ' ')
if [ -z "$other" ]; then ok "$DROPDIR: nothing else in it but the stock restrict.conf (and the files reported above)"
else info "$DROPDIR holds more: $other- not from 04"; fi
absent $NAVDROPDIR/nacu04-nomap.conf "our drop-in: the hook for the navigation (no \"Area not mapped\" over our map)"
if [ "$(md5 "$NAVUNIT")" = "$NAVUNIT_MD5" ] && [ "$(md5 "$NAVDROPDIR/navapp-patch.conf")" = "$NAVPATCH_MD5" ] &&
   [ "$(md5 "$NAVDROPDIR/restrict.conf")" = "$NAVRESTRICT_MD5" ]; then
    ok "$NAVUNIT and its drop-ins navapp-patch.conf, restrict.conf = stock (04 never changes them)"
else
    info "$NAVUNIT or its stock drop-ins differ from the 44.07.33.32 dump (04 never changes them)"
fi
other=$(ls -A "$NAVDROPDIR" 2>/dev/null | grep -v -e '^navapp-patch.conf$' -e '^restrict.conf$' -e '^nacu04-nomap.conf$' | tr '\n' ' ')
if [ -z "$other" ]; then ok "$NAVDROPDIR: nothing else in it but the two stock files (and our drop-in, if reported above)"
else info "$NAVDROPDIR holds more: $other- not from 04"; fi
absent $SYSD/nacu-clusternav.service "our unit: the map program"
absent $SYSD/multi-user.target.wants/nacu-clusternav.service "the link that starts it"
absent /opt/nac-unchained/features/04-cluster-nav "the feature folder"
absent /run/systemd/system/oip-pi-androidauto.service.d/nacu04-hook.conf "a test drop-in of hookrun.sh (gone with a reboot or hookrun.sh stop)"
absent /run/systemd/system/navapp.service.d/nacu04-nomap-test.conf "a test drop-in of try-nomap.sh (gone with a reboot or try-nomap.sh stop)"
# (not the copied NAC_UNCHAINED folder this script runs from - it may lie in /var)
found=$(find /bin /sbin /lib /usr /etc /opt /var /home/root 2>/dev/null | grep -v "^$PKG/" |
        grep -E 'nacu04|clusternav|04-cluster-nav|nacu-hello|nacu-fbinfo|nacu-check4' |
        grep -v -e "^$DROPDIR/nacu04-frametap.conf$" -e "^$SYSD/nacu-clusternav.service$" -e "^$NAVDROPDIR/nacu04-nomap.conf$" \
                -e "^$SYSD/multi-user.target.wants/nacu-clusternav.service$" -e '^/opt/nac-unchained/features/04-cluster-nav')
if [ -z "$found" ]; then
    ok "no other file with our names in /bin /sbin /lib /usr /etc /opt /var /home/root"
else
    for f in $found; do left "a file with our name: $f"; done
fi

echo "== running now"
p=$(pidof nacu-clusternav 2>/dev/null)
if [ -z "$p" ]; then ok "no nacu-clusternav process (the map program)"
else left "nacu-clusternav is running (pid $p)"; fi
a=$(pidof conn_AndroidAutoProjection.out 2>/dev/null | cut -d' ' -f1)
if [ -z "$a" ]; then
    info "the Android Auto service does not run now - its libraries not checked"
else
    libs=$(grep -o -E 'libnacu04[0-9a-z_-]*\.so|libnacu-hello\.so' "/proc/$a/maps" 2>/dev/null | sort -u | tr '\n' ' ')
    if [ -z "$libs" ]; then ok "the Android Auto service (pid $a) has none of the libraries of 04 (frame tap, test hooks)"
    else left "the Android Auto service (pid $a) still has: $libs- gone after the reboot"; fi
    olibs=$(grep -o -E 'libnacu[0-9a-z_-]*\.so' "/proc/$a/maps" 2>/dev/null | grep -v -e '^libnacu04' -e '^libnacu-hello' | sort -u | tr '\n' ' ')
    [ -n "$olibs" ] && info "the Android Auto service has libraries of other features: $olibs- not from 04"
    pre=$(tr '\0' '\n' < "/proc/$a/environ" 2>/dev/null | grep '^LD_PRELOAD=')
    if [ -z "$pre" ]; then
        ok "the Android Auto service runs without LD_PRELOAD"
    elif echo "$pre" | grep -q -e '04-cluster-nav' -e 'libnacu04' -e 'libnacu-hello'; then
        left "the Android Auto service still runs with $pre - gone after the reboot"
    else
        info "the Android Auto service runs with $pre - other features, not 04"
    fi
fi
n=$(pidof NavigationApp 2>/dev/null | cut -d' ' -f1)
if [ -z "$n" ]; then
    info "the navigation does not run now - its libraries not checked"
elif grep -q libnacu04nomap "/proc/$n/maps" 2>/dev/null; then
    left "the navigation (pid $n) still has our hook libnacu04nomap.so (without the flag it changes nothing) - gone after the reboot"
else
    ok "the navigation (pid $n) runs without our hook"
fi
s=$(systemctl show -p LoadState nacu-clusternav.service 2>/dev/null)
case "$s" in
    *=loaded*) left "systemd still has nacu-clusternav.service loaded ($s) - gone after a reboot" ;;
    *) ok "systemd: nacu-clusternav.service not loaded (${s:-no answer})" ;;
esac
t=$(ls /tmp 2>/dev/null | grep -E 'nacu04|clusternav|nacu-probe4|nacu-check4' | grep -v "^${OUT##*/}$" | tr '\n' ' ')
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
if [ "$LEFT" = 0 ]; then echo "RESULT: no trace of feature 04 (it changes no stock file and keeps no backups)"
else echo "RESULT: $LEFT trace(s) of feature 04 - see the LEFT lines"; fi
} > "$OUT" 2>&1
cat "$OUT"
if cp "$OUT" "$HERE/" 2>/dev/null; then
    sync; echo "[NAC UNCHAINED/04] report saved next to this script: $HERE/${OUT##*/}"
else
    echo "[NAC UNCHAINED/04] report stays in $OUT"
fi
[ "$LEFT" = 0 ]
