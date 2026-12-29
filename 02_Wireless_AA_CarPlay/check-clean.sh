#!/bin/sh
# ============================================================================
# NAC UNCHAINED - 02 Wireless Android Auto / CarPlay - check-clean.sh (version 8, 28.12:
# also the track of a wireless CarPlay session - its service, its two libraries, our player's files; version 7, 25.12:
# also nacu02-bus and its service; version 6, 14.12: also the four firewall rules of the CarPlay watcher for the hotspot; version 5, 04.12:
# wireless CarPlay is part of the feature - its parts of the shared LD_PRELOAD lists of the
# media and CarPlay services, its watcher unit; version 4, 26.11;
# version 4: also the test library of cpw-try.sh in the CarPlay service;
# version 3: also the traces of the wireless CarPlay try cpw-try.sh)
# READ-ONLY: does feature 02 (or a test run of wl-try.sh / usbrec.sh / aabt-try.sh / cpw-try.sh) leave
# anything on this NAC? Run as root after uninstall.sh and a reboot (or any
# time - it only reports):
#     sh 02_Wireless_AA_CarPlay/check-clean.sh
# - files: our library in the shared LD_PRELOAD list of the Android Auto
#   service, the stock unit of that service and its stock restrict.conf (md5
#   against the 44.07.33.32 dump; the same in 44.06.44.22), our unit and its link, the feature folder,
#   test drop-ins of wl-try.sh and usbrec.sh (Android Auto service) and of
#   aabt-try.sh (Bluetooth service) in /run, any file with our names in /bin
#   /sbin /lib /usr /etc /opt /var /home/root; the stock firewall rules folder
#   holds no file of ours;
# - running now: the watcher, our transport (and the test libraries) in the
#   Android Auto service, LD_PRELOAD in its environment, the test library of
#   aabt-try.sh in the Bluetooth service, our firewall rules, systemd, our
#   files in /tmp (RAM).
# - 02 changes no stock file and keeps no backups.
# Lines: OK / LEFT (a trace of 02) / INFO. Never an address or a network name.
# Report: nacu-check2-<time>.txt next to this script.
# ============================================================================
HERE=$(cd "$(dirname "$0")" && pwd)
PKG=$(cd "$HERE/.." && pwd)        # the copied NAC_UNCHAINED folder (installers, tools - not on the NAC "for good")
STAMP=$(date +%Y%m%d-%H%M%S)
OUT=/tmp/nacu-check2-$STAMP.txt
SYSD=/etc/systemd/system
AAUNIT=$SYSD/oip-pi-androidauto.service
AAUNIT_MD5=f511829d2313a4e804b60b4d29ea5801         # stock, 44.07.33.32 dump
DROPDIR=$SYSD/oip-pi-androidauto.service.d
RESTRICT_MD5=9b51fb95f4f6c95beaf5f8abedbd81a7       # its stock restrict.conf
PORT=5277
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
echo "NAC UNCHAINED / 02 - traces of feature 02 on this NAC, $(date '+%Y-%m-%d %H:%M:%S') (read-only)"
echo "== files"
SHARED=$DROPDIR/zz-nacu-preload.conf
if [ ! -e "$SHARED" ]; then
    ok "$SHARED absent (the shared LD_PRELOAD list: no feature preloads into the Android Auto service)"
elif grep -q -e '02-wireless-aa' -e 'libnacu02' "$SHARED"; then
    left "$SHARED still lists the transport of 02 - sh /opt/nac-unchained/preload-sync.sh writes it again"
else
    info "$SHARED is there without anything of 02 - the shared list of other features: $(sed -n 's/^Environment="LD_PRELOAD=\(.*\)"$/\1/p' "$SHARED")"
fi
if [ "$(md5 "$AAUNIT")" = "$AAUNIT_MD5" ]; then ok "$AAUNIT = stock (02 never changes it)"
else info "$AAUNIT differs from the 44.07.33.32 dump (02 never changes it)"; fi
if [ "$(md5 "$DROPDIR/restrict.conf")" = "$RESTRICT_MD5" ]; then ok "$DROPDIR/restrict.conf = stock (02 never changes it)"
else info "$DROPDIR/restrict.conf differs from the 44.07.33.32 dump or is missing (02 never changes it)"; fi
other=$(ls -A "$DROPDIR" 2>/dev/null | grep -v -e '^restrict.conf$' -e '^zz-nacu-preload.conf$' | tr '\n' ' ')
if [ -z "$other" ]; then ok "$DROPDIR: nothing else in it but the stock restrict.conf (and the shared list, if reported above)"
else info "$DROPDIR holds more: $other- not from 02"; fi
for u in mms.service oip-pi-dipo.service; do
    sh2=$SYSD/$u.d/zz-nacu-preload.conf
    if [ ! -e "$sh2" ]; then ok "$sh2 absent (the shared LD_PRELOAD list of $u: no feature preloads into it)"
    elif grep -q -e '02-wireless-aa' -e 'libnacu02' "$sh2"; then left "$sh2 still lists a library of 02 (wireless CarPlay) - sh /opt/nac-unchained/preload-sync.sh writes it again"
    else info "$sh2 is there without anything of 02 - the shared list of other features"; fi
done
absent $SYSD/nacu-wireless-aa.service "our unit: the watcher"
absent $SYSD/nacu-wireless-cp.service "our unit: the CarPlay watcher"
absent $SYSD/multi-user.target.wants/nacu-wireless-cp.service "the link that starts it"
absent $SYSD/multi-user.target.wants/nacu-wireless-aa.service "the link that starts it"
absent $SYSD/nacu-wireless-bus.service "our unit: the Wi-Fi chip's bus"
absent $SYSD/multi-user.target.wants/nacu-wireless-bus.service "the link that starts it"
absent $SYSD/nacu-wireless-track.service "our unit: the track of wireless CarPlay"
absent $SYSD/multi-user.target.wants/nacu-wireless-track.service "the link that starts it"
absent /opt/nac-unchained/features/02-wireless-aa "the feature folder"
absent /run/systemd/system/oip-pi-androidauto.service.d/zz-nacu02-wl.conf "a test drop-in of wl-try.sh (gone with a reboot or wl-try.sh stop)"
absent /run/systemd/system/oip-pi-androidauto.service.d/zz-nacu02-usbrec.conf "a test drop-in of usbrec.sh (gone with a reboot or usbrec.sh stop)"
absent /run/systemd/system/bluetooth.service.d/zz-nacu02-aabt.conf "a test drop-in of aabt-try.sh (gone with a reboot or aabt-try.sh stop)"
absent /run/systemd/system/mms.service.d/zz-nacu02-cpw.conf "a test drop-in of cpw-try.sh, wireless CarPlay (gone with a reboot or cpw-try.sh stop)"
absent /run/systemd/system/oip-pi-dipo.service.d/zz-nacu02-dipo.conf "a test drop-in of cpw-try.sh in the CarPlay service (gone with a reboot or cpw-try.sh stop)"
f=$(ls /var/oip/iptables 2>/dev/null | grep -i -e nacu -e wireless | tr '\n' ' ')
if [ -z "$f" ]; then ok "/var/oip/iptables (the stock firewall rules): no file of ours (02 never writes there)"
else left "/var/oip/iptables holds: $f"; fi
# (not the copied NAC_UNCHAINED folder this script runs from - it may lie in /var)
found=$(find /bin /sbin /lib /usr /etc /opt /var /home/root 2>/dev/null | grep -v "^$PKG/" |
        grep -E 'nacu02|wireless-aa|wireless-cp|wireless-bus|wireless-track|nacu_track|nacu-check2' |
        grep -v -e "^$SYSD/nacu-wireless-aa.service$" -e "^$SYSD/multi-user.target.wants/nacu-wireless-aa.service$" \
                -e "^$SYSD/nacu-wireless-cp.service$" -e "^$SYSD/multi-user.target.wants/nacu-wireless-cp.service$" \
                -e "^$SYSD/nacu-wireless-bus.service$" -e "^$SYSD/multi-user.target.wants/nacu-wireless-bus.service$" \
                -e "^$SYSD/nacu-wireless-track.service$" -e "^$SYSD/multi-user.target.wants/nacu-wireless-track.service$" \
                -e '^/opt/nac-unchained/features/02-wireless-aa')
if [ -z "$found" ]; then
    ok "no other file with our names in /bin /sbin /lib /usr /etc /opt /var /home/root"
else
    for x in $found; do left "a file with our name: $x"; done
fi

echo "== running now"
w=$(systemctl is-active nacu-wireless-aa.service 2>/dev/null)
case "$w" in
    active|activating) left "the watcher nacu-wireless-aa.service is $w" ;;
    *) ok "the watcher is not running (${w:-no answer})" ;;
esac
w=$(systemctl is-active nacu-wireless-cp.service 2>/dev/null)
case "$w" in
    active|activating) left "the CarPlay watcher nacu-wireless-cp.service is $w" ;;
    *) ok "the CarPlay watcher is not running (${w:-no answer})" ;;
esac
w=$(systemctl is-active nacu-wireless-track.service 2>/dev/null)
case "$w" in
    active|activating) left "the track service nacu-wireless-track.service is $w" ;;
    *) ok "the track service is not running (${w:-no answer})" ;;
esac
b=""
for q in /proc/[0-9]*; do [ "$(cat "$q/comm" 2>/dev/null)" = nacu02-bus ] && b="$b ${q##*/}"; done
if [ -z "$b" ]; then ok "nacu02-bus (the Wi-Fi chip's bus) is not running"
else left "nacu02-bus (the Wi-Fi chip's bus) runs: pid$b"; fi
a=""
for q in /proc/[0-9]*; do [ "$(cat "$q/comm" 2>/dev/null)" = conn_AndroidAut ] && { a=${q##*/}; break; }; done
if [ -z "$a" ]; then
    info "the Android Auto service does not run now - its libraries not checked"
else
    libs=$(grep -o -E 'libnacu02[0-9a-z_-]*\.so' "/proc/$a/maps" 2>/dev/null | sort -u | tr '\n' ' ')
    if [ -z "$libs" ]; then ok "the Android Auto service (pid $a) has none of the libraries of 02 (transport, test recorder)"
    else left "the Android Auto service (pid $a) still has: $libs- gone after the reboot"; fi
    olibs=$(grep -o -E 'libnacu[0-9a-z_-]*\.so' "/proc/$a/maps" 2>/dev/null | grep -v '^libnacu02' | sort -u | tr '\n' ' ')
    [ -n "$olibs" ] && info "the Android Auto service has libraries of other features: $olibs- not from 02"
    pre=$(tr '\0' '\n' < "/proc/$a/environ" 2>/dev/null | grep '^LD_PRELOAD=')
    if [ -z "$pre" ]; then
        ok "the Android Auto service runs without LD_PRELOAD"
    elif echo "$pre" | grep -q -e '02-wireless-aa' -e 'libnacu02'; then
        left "the Android Auto service still runs with $pre - gone after the reboot"
    else
        info "the Android Auto service runs with $pre - other features, not 02"
    fi
fi
b=""
for q in /proc/[0-9]*; do
    case "$(cat "$q/comm" 2>/dev/null)" in btsvc_main*) b="$b ${q##*/}" ;; esac
done
if [ -z "$b" ]; then
    info "the Bluetooth service does not run now - its libraries not checked"
else
    bl=$(for q in $b; do grep -o -E 'libnacu02[0-9a-z_-]*\.so' "/proc/$q/maps" 2>/dev/null; done | sort -u | tr '\n' ' ')
    if [ -z "$bl" ]; then ok "the Bluetooth service (pid$b) has no library of 02 (the test library of aabt-try.sh)"
    else left "the Bluetooth service (pid$b) still has: $bl- gone after the reboot or aabt-try.sh stop"; fi
fi
m=""
for q in /proc/[0-9]*; do
    case "$(cat "$q/comm" 2>/dev/null)" in ipod-player|mms) m="$m ${q##*/}" ;; esac
done
ml=$(for q in $m; do grep -o -e 'libnacu02cpw\.so' -e 'libnacu02trkp\.so' "/proc/$q/maps" 2>/dev/null; done | sort -u | tr '\n' ' ')
if [ -z "$ml" ]; then ok "the media service and ipod-player have no library of 02 (wireless CarPlay)"
else left "the media service or ipod-player still has: $ml- gone after the reboot"; fi
d=""
for q in /proc/[0-9]*; do
    case "$(cat "$q/comm" 2>/dev/null)" in conn_DigitalIPo*) d="$d ${q##*/}" ;; esac
done
if [ -z "$d" ]; then
    info "the CarPlay service does not run now - its libraries not checked"
else
    dl=$(for q in $d; do grep -o -e 'libnacu02dipo\.so' -e 'libnacu02trk\.so' "/proc/$q/maps" 2>/dev/null; done | sort -u | tr '\n' ' ')
    if [ -z "$dl" ]; then ok "the CarPlay service (pid$d) has no library of 02 (wireless CarPlay)"
    else left "the CarPlay service (pid$d) still has: $dl- gone after the reboot"; fi
fi
n=0
for c in OUTPUT INPUT; do
    iptables -w -S "$c" 2>/dev/null | grep -q -e "-i unifi1 .*--sport $PORT" -e "-o unifi1 .*--dport $PORT" && n=$((n + 1))
done
if [ "$n" = 0 ]; then ok "no firewall rule of ours (port $PORT on unifi1)"
else left "$n firewall chain(s) still have our rule for port $PORT on unifi1 - gone after the reboot"; fi
# (version 6) the CarPlay watcher's four, for the hotspot (iptables -S shows them with "-m tcp" / "-m udp")
n=0
for c in INPUT OUTPUT; do
    k=$(iptables -w -S "$c" 2>/dev/null | grep -c -e "-[io] unifi1 .*--sport 1024:65535 --dport 1024:65535 -j ACCEPT")
    n=$((n + ${k:-0}))
done
if [ "$n" = 0 ]; then ok "no firewall rule of ours for wireless CarPlay (unifi1, ports 1024-65535)"
else left "$n firewall rule(s) of ours for wireless CarPlay still there (unifi1, ports 1024-65535) - gone after the reboot"; fi
s=$(systemctl show -p LoadState nacu-wireless-aa.service 2>/dev/null)
case "$s" in
    *=loaded*) left "systemd still has nacu-wireless-aa.service loaded ($s) - gone after a reboot" ;;
    *) ok "systemd: nacu-wireless-aa.service not loaded (${s:-no answer})" ;;
esac
for u in nacu-wireless-cp.service nacu-wireless-bus.service nacu-wireless-track.service; do
    s=$(systemctl show -p LoadState $u 2>/dev/null)
    case "$s" in
        *=loaded*) left "systemd still has $u loaded ($s) - gone after a reboot" ;;
        *) ok "systemd: $u not loaded (${s:-no answer})" ;;
    esac
done
t=$(ls /tmp 2>/dev/null | grep -E 'nacu02|nacu-wl|wireless-aa|wireless-cp|nacu-cpw' | grep -v "^${OUT##*/}$" | tr '\n' ' ')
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
if [ "$LEFT" = 0 ]; then echo "RESULT: no trace of feature 02 (it changes no stock file and keeps no backups)"
else echo "RESULT: $LEFT trace(s) of feature 02 - see the LEFT lines"; fi
} > "$OUT" 2>&1
cat "$OUT"
if cp "$OUT" "$HERE/" 2>/dev/null; then
    sync; echo "[NAC UNCHAINED/02] report saved next to this script: $HERE/${OUT##*/}"
else
    echo "[NAC UNCHAINED/02] report stays in $OUT"
fi
