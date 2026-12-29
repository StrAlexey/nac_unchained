#!/bin/sh
# 16 Bluetooth First: puts its unit in place (a file DISABLED here: takes it away) and starts or stops it. Run at every start
# by the framework, by hand after a change of ./config; --status only shows; --fits: is this the right NAC?
# Nothing of the stock system is changed: one unit file and one link of our own.
R=${NACU_ROOT:-}; D=$R/opt/nac-unchained/features/16-bluetooth-first; U=nacu16-first.service; S=$R/etc/systemd/system
UD=$S/$U; UW=$S/basic.target.wants/$U; F=0
say() { echo "16-bluetooth-first: $*"; }
fail() { echo "16-bluetooth-first: !! $*"; F=1; }
D2=$R/opt/nac-unchained/features/02-wireless-aa
if [ "$1" = --fits ]; then
    [ -f "$D2/wireless-cp-run.sh" ] || { fail "feature 02 has to be installed first (02_Wireless_AA_CarPlay): it opens CarPlay on the hotspot"; exit 1; }
    for x in iptables iptables-restore; do [ -x "$R/usr/sbin/$x" ] || { fail "no /usr/sbin/$x"; exit 1; }; done
    exit 0
fi
if [ "$1" = --status ]; then
    if [ -e "$D/DISABLED" ]; then say "switched off"; elif cmp -s "$D/$U" "$UD" && [ -L "$UW" ]; then say "installed; settings: $(grep -E '^(WAIT_BT|RETRY)=' "$D/config" | tr '\n' ' ')"
    else say "!! the unit is not in place"; fi
    say "running: $(systemctl is-active nacu16-first.service 2>/dev/null)"; [ -f "$D2/wireless-cp-run.sh" ] || say "!! feature 02 is not there: nothing to wait for"; [ -f "${NACU_TMP:-/tmp}/nacu16-first.log" ] && tail -n 5 "${NACU_TMP:-/tmp}/nacu16-first.log"
    exit 0
fi
rw() { mount -o remount,rw / 2>/dev/null; }
if [ -e "$D/DISABLED" ]; then
    if [ -e "$UD" ] || [ -L "$UW" ]; then
        rw; systemctl stop $U 2>/dev/null
        rm -f "${UW:?}" "${UD:?}" && say "unit removed" || fail "cannot remove the unit"
        systemctl daemon-reload 2>/dev/null; fi
    exit $F
fi
new=0
if ! cmp -s "$D/$U" "$UD"; then
    rw; if cp "$D/$U" "$UD.new" && cmp -s "$D/$U" "$UD.new" && chmod 644 "$UD.new" && mv -f "$UD.new" "$UD"; then new=1; say "unit installed"; else fail "cannot write $UD"; fi
fi
if [ ! -L "$UW" ]; then rw; mkdir -p "${UW%/*}" && ln -s "../$U" "$UW" && new=1 || fail "cannot link $UW"; fi
[ "$new" = 1 ] && systemctl daemon-reload 2>/dev/null
# at a start of the NAC the unit comes by itself; by hand (install, change of the config) it starts over
[ "$F" = 0 ] && systemctl --no-block restart $U 2>/dev/null
exit $F
