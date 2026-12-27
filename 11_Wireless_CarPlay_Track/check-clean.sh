#!/bin/sh
# ============================================================================
# NAC UNCHAINED - 11 Wireless CarPlay track - check-clean.sh (version 1, 27.12)
# READ-ONLY: does feature 11 leave anything on this NAC? Run as root after
# uninstall.sh and a reboot (or any time - it only reports):
#     sh 11_Wireless_CarPlay_Track/check-clean.sh
# Lines: OK / LEFT (a trace of 11) / INFO. Exit code: 0 = no trace.
# Report: nacu-check11-<time>.txt next to this script.
# NACU_ROOT / NACU_TMP are only for tests on a PC (empty on the NAC).
# ============================================================================
R=${NACU_ROOT:-}
TMPD=${NACU_TMP:-/tmp}
HERE=$(cd "$(dirname "$0")" && pwd)
PKG=$(cd "$HERE/.." && pwd)
OUT=$TMPD/nacu-check11-$(date +%Y%m%d-%H%M%S).txt
ID=11-cp-track
SYSD=$R/etc/systemd/system
FEAT=$R/opt/nac-unchained/features/$ID
UNIT=$SYSD/nacu-cp-track.service
WANTS=$SYSD/multi-user.target.wants/nacu-cp-track.service
DROP=$SYSD/oip-pi-dipo.service.d/zz-nacu-preload.conf
LEFT=0
ok()   { echo "  OK    $*"; }
left() { echo "  LEFT  $*"; LEFT=$((LEFT + 1)); }
info() { echo "  INFO  $*"; }
absent() {
    if [ -e "$1" ] || [ -L "$1" ]; then left "$1 is still there ($2)"; else ok "$1 absent ($2)"; fi
}

[ -n "$R" ] || [ "$(id -u)" = 0 ] || { echo "run as root"; exit 1; }
{
echo "NAC UNCHAINED / 11 - traces of feature 11 on this NAC, $(date '+%Y-%m-%d %H:%M:%S') (read-only)"
echo "== files"
absent "$FEAT" "the feature folder"
absent "$UNIT" "our unit"
absent "$WANTS" "the link that starts it"
absent "$R/var/lib/mms/nacu_track.db" "what the media service kept of our player"
if grep -q 'libnacu11trk\.so' "$DROP" 2>/dev/null; then left "$DROP still names our library"
else ok "the CarPlay service gets no library of 11"; fi
found=$(find "$R/bin" "$R/sbin" "$R/lib" "$R/usr" "$R/etc" "$R/opt" "$R/var" "$R/home/root" 2>/dev/null | grep -v "^$PKG/" |
        grep -E '11-cp-track|nacu11|nacu-cp-track|nacu-check11-' | grep -v -e "^$FEAT" -e "^$UNIT\$" -e "^$WANTS\$")   # those: above
if [ -z "$found" ]; then ok "no other file with our names in /bin /sbin /lib /usr /etc /opt /var /home/root"
else for f in $found; do left "a file with our name: $f"; done; fi

echo "== running now"
l=""
for d in "$R"/proc/[0-9]*; do
    case "$(cat "$d/comm" 2>/dev/null)" in ipod-player|conn_DigitalIPo*) grep -q 'libnacu11trk' "$d/maps" 2>/dev/null && l="$l ${d##*/}" ;; esac
done
if [ -z "$l" ]; then ok "no library of 11 in the CarPlay service or an ipod-player"
else left "a library of 11 is still loaded (pid$l) - gone after a reboot"; fi
t=$(ls "$TMPD" 2>/dev/null | grep -E 'nacu11|nacu-check11-' | grep -v "^${OUT##*/}$" | tr '\n' ' ')
[ -z "$t" ] || info "in /tmp (RAM, gone after a reboot): $t"

echo "== other NAC UNCHAINED features"
f=$(ls "$R/opt/nac-unchained/features" 2>/dev/null | tr '\n' ' ')
if [ -n "$f" ]; then info "installed: $f- the shared framework stays for them"
elif [ -e "$SYSD/nac-unchained.service" ] || [ -e "$R/opt/nac-unchained/boot-apply.sh" ]; then left "no feature installed, but the shared framework is still there"
else ok "no feature installed and no framework"; fi

echo
if [ "$LEFT" = 0 ]; then echo "RESULT: no trace of feature 11 (it changes no stock file)"
else echo "RESULT: $LEFT trace(s) of feature 11 - see the LEFT lines"; fi
} > "$OUT" 2>&1
cat "$OUT"
if cp "$OUT" "$HERE/" 2>/dev/null; then sync; echo "[NAC UNCHAINED/11] report saved next to this script: $HERE/${OUT##*/}"
else echo "[NAC UNCHAINED/11] report stays in $OUT"; fi
[ "$LEFT" = 0 ]
