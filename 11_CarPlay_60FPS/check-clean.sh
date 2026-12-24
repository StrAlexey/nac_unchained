#!/bin/sh
# ============================================================================
# NAC UNCHAINED - 11 CarPlay 60 FPS - check-clean.sh
# READ-ONLY: does feature 11 leave anything on this NAC? Run as root after
# uninstall.sh and a reboot (or any time - it only reports):
#     sh 11_CarPlay_60FPS/check-clean.sh
# - files 11 changes and gives back: our place(s) (md5 of the 32 bytes there)
#   and each file as a whole against the dump of its firmware; mode and owner
#   against the emergency copies;
# - files of its own: the feature folder, half-written copies, any other file
#   with our names in /bin /sbin /lib /usr /etc /opt /var /home/root;
# - running now: programs that still run with a file 11 has changed or given
#   back since they started;
# - kept by design (like the backups of every NAC UNCHAINED feature): the
#   emergency copies in /opt/nac-unchained/backup/11-carplay-60fps.
# Lines: OK / LEFT (a trace of 11) / KEPT (by design) / INFO.
# Report: nacu-check11-<time>.txt next to this script. Exit code: 0 = no trace.
# NACU_ROOT / NACU_TMP are only for tests on a PC (empty on the NAC).
# ============================================================================
R=${NACU_ROOT:-}
TMPD=${NACU_TMP:-/tmp}
HERE=$(cd "$(dirname "$0")" && pwd)
PKG=$(cd "$HERE/.." && pwd)        # the copied NAC_UNCHAINED folder (installers, tools - not on the NAC "for good")
OUT=$TMPD/nacu-check11-$(date +%Y%m%d-%H%M%S).txt
ID=11-carplay-60fps
SYSD=$R/etc/systemd/system
FEAT=$R/opt/nac-unchained/features/$ID
BKP=$R/opt/nac-unchained/backup/$ID
CPAL=$R/usr/lib/ovip/Conn/libCarPlayAL.so.1.0.0
CPAL_MD5=4fa4968e833f88010818a883d1798441      # stock, 44.06.44.22 dump
CPAL_MD5_OURS=7d25256f6f2656f8bb06b89472f2f988 # with our place only
SHARED=' (features 03 and 05 change other places of this file)'
LEFT=0
ok()   { echo "  OK    $*"; }
left() { echo "  LEFT  $*"; LEFT=$((LEFT + 1)); }
kept() { echo "  KEPT  $*"; }
info() { echo "  INFO  $*"; }
md5()  { md5sum "$1" 2>/dev/null | cut -c1-32; }
win_md5() { dd if="$1" bs=1 skip="$2" count=32 2>/dev/null | md5sum | cut -d' ' -f1; }
lsl() { ls -ld "$1" 2>/dev/null | awk '{ print $1, $3, $4 }'; }      # mode, owner, group (the NAC has no stat)
attrs() {    # attrs <file>: its mode and owner against the emergency copy (made with cp -p before the first change)
    [ -f "$BKP/${1##*/}" ] || return 0
    at_n=$(lsl "$1"); at_b=$(lsl "$BKP/${1##*/}")
    if [ "$at_n" = "$at_b" ]; then ok "$1 mode and owner as before the first change: $at_n"
    else left "$1 mode and owner: $at_n - before the first change: $at_b (the emergency copy)"; fi
}
place() {    # FILE WINDOW ORIG OURS WHERE [OURS-V1]
    [ -f "$1" ] || { info "$1 not found"; return; }
    w=$(win_md5 "$1" "$2")
    if [ "$w" = "$3" ]; then ok "$1 $5: stock code"
    elif [ "$w" = "$4" ] || { [ -n "$6" ] && [ "$w" = "$6" ]; }; then left "$1 $5: OUR code is still there"
    else info "$1 $5: neither the stock code nor ours (another firmware, or another change there)"; fi
}
whole() {    # FILE STOCK-MD5 OURS-MD5 [OURS-V1-MD5]: the file as a whole
    [ -f "$1" ] || return 0
    m=$(md5 "$1")
    if [ "$m" = "$2" ]; then ok "$1 = stock (md5 as in the firmware dump)"; attrs "$1"
    elif [ "$m" = "$3" ] || { [ -n "$4" ] && [ "$m" = "$4" ]; }; then left "$1 = exactly the file with our change"
    elif cmp -s "$1" "$BKP/${1##*/}"; then ok "$1 = as 11 first saw it (the emergency copy)"
    else info "$1: md5 ${m:-none} is neither the stock one of the dump nor ours$SHARED"; fi
}

[ -n "$R" ] || [ "$(id -u)" = 0 ] || { echo "run as root"; exit 1; }
{
echo "NAC UNCHAINED / 11 - traces of feature 11 on this NAC, $(date '+%Y-%m-%d %H:%M:%S') (read-only)"
echo "== files 11 changes (and gives back)"
place "$CPAL" 387444 808cb2e9b1801db855b76c85fe2021b5 90db67881974cff339508ee8504b18dc 0x5e978
whole "$CPAL" $CPAL_MD5 $CPAL_MD5_OURS
echo "== files of its own"
if [ -e "$FEAT" ]; then left "$FEAT is still there (installed$([ -e "$FEAT/DISABLED" ] && echo ", switched off"))"
else ok "$FEAT absent (the feature folder)"; fi
old13=$R/opt/nac-unchained/features/13-carplay-60fps
[ ! -e "$old13" ] || left "$old13 is still there (this feature under its former number)"
half=$(ls -d "$CPAL.nacu11-tmp" "$BKP"/*.part "$BKP"/*.new 2>/dev/null)
if [ -z "$half" ]; then ok "no half-written copy next to any of these files"
else for f in $half; do left "a half-written copy (the power went off in the middle?): $f"; done; fi
if [ -d "$BKP" ]; then
    for f in $(ls -A "$BKP" | grep -v -e '\.part$' -e '\.new$'); do
        same=""
        for g in "$CPAL"; do [ "${g##*/}" = "$f" ] && [ -f "$g" ] && cmp -s "$g" "$BKP/$f" && same=" = the file that works now"; done
        kept "$BKP/$f - emergency copy$same (stays by design; harmless)"
    done
else
    ok "$BKP absent (no emergency copies)"
fi
found=$(find "$R/bin" "$R/sbin" "$R/lib" "$R/usr" "$R/etc" "$R/opt" "$R/var" "$R/home/root" 2>/dev/null | grep -v "^$PKG/" |
        grep -E '11-carplay-60fps|nacu11-|nacu-check11-' | grep -v -e "^$BKP" -e "^$FEAT" -e '-tmp$')
if [ -z "$found" ]; then ok "no other file with our names in /bin /sbin /lib /usr /etc /opt /var /home/root"
else for f in $found; do left "a file with our name: $f"; done; fi

echo "== running now"
n=0
for f in "$CPAL"; do
    p=$(grep -lF "${f#"$R"} (deleted)" "$R"/proc/[0-9]*/maps 2>/dev/null | sed 's#/maps$##; s#.*/##' | tr '\n' ' ')
    [ -n "$p" ] || continue
    n=1; left "${f##*/} was changed or given back after a program had loaded it (pid ${p% }): that program works with the old one until the reboot"
done
[ "$n" = 1 ] || ok "no program runs with an older copy of the files above"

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
if [ "$LEFT" = 0 ]; then echo "RESULT: no trace of feature 11 (only its emergency copies, kept by design)"
else echo "RESULT: $LEFT trace(s) of feature 11 - see the LEFT lines"; fi
} > "$OUT" 2>&1
cat "$OUT"
if cp "$OUT" "$HERE/" 2>/dev/null; then
    sync; echo "[NAC UNCHAINED/11] report saved next to this script: $HERE/${OUT##*/}"
else
    echo "[NAC UNCHAINED/11] report stays in $OUT"
fi
[ "$LEFT" = 0 ]
