#!/bin/sh
# 11 Auto return: puts its unit in place (a file DISABLED here: takes it away) and starts or stops it. Run at every start
# by the framework, by hand after a change of ./config; --status only shows; --fits: is this the right NAC?
# Nothing of the stock system is changed: one unit file and one link of our own.
R=${NACU_ROOT:-}; D=$R/opt/nac-unchained/features/11-auto-return; U=nacu11-return.service; S=$R/etc/systemd/system
UD=$S/$U; UW=$S/basic.target.wants/$U; F=0
say() { echo "11-auto-return: $*"; }
fail() { echo "11-auto-return: !! $*"; F=1; }
if [ "$1" = --fits ]; then
    [ -x "$R/usr/bin/dbus-send" ] || { fail "no /usr/bin/dbus-send"; exit 1; }
    grep -qF requestShowCPMainScreen "$R/usr/lib/ovip/Conn/libInternetHMILib.so.1.0.0" 2>/dev/null || { fail "this firmware does not have the call this feature needs"; exit 1; }
    exit 0
fi
if [ "$1" = --status ]; then
    if [ -e "$D/DISABLED" ]; then say "switched off"; elif cmp -s "$D/$U" "$UD" && [ -L "$UW" ]; then say "installed; settings: $(grep -E '^(SECONDS_IDLE|SCREENS)=' "$D/config" | tr '\n' ' ')"
    else say "!! the unit is not in place"; fi
    say "running: $(pidof nacu11-return || echo no)"; [ -f "${NACU_TMP:-/tmp}/nacu11-return.log" ] && tail -n 5 "${NACU_TMP:-/tmp}/nacu11-return.log"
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
chmod 755 "$D/nacu11-return" 2>/dev/null
[ "$new" = 1 ] && systemctl daemon-reload 2>/dev/null
# at a start of the NAC the unit comes by itself; by hand (install, change of the config) it starts over
[ "$F" = 0 ] && systemctl --no-block restart $U 2>/dev/null
exit $F
