#!/bin/sh
# ============================================================================
# NAC UNCHAINED - 12 CarPlay cover - check-clean.sh
# READ-ONLY: does feature 12 leave anything on this NAC? Run as root after
# uninstall.sh and a reboot (or any time - it only reports):
#     sh 12_CarPlay_Cover/check-clean.sh
# - files 12 changes and gives back: our place(s) (md5 of the 32 bytes there)
#   and each file as a whole against the dump of its firmware; mode and owner
#   against the emergency copies;
# - files of its own: the feature folder, half-written copies, any other file
#   with our names in /bin /sbin /lib /usr /etc /opt /var /home/root;
# - running now: programs that still run with a file 12 has changed or given
#   back since they started;
# - kept by design (like the backups of every NAC UNCHAINED feature): the
#   emergency copies in /opt/nac-unchained/backup/12-carplay-cover.
# Lines: OK / LEFT (a trace of 12) / KEPT (by design) / INFO.
# Report: nacu-check12-<time>.txt next to this script. Exit code: 0 = no trace.
# NACU_ROOT / NACU_TMP are only for tests on a PC (empty on the NAC).
# ============================================================================
R=${NACU_ROOT:-}
TMPD=${NACU_TMP:-/tmp}
HERE=$(cd "$(dirname "$0")" && pwd)
PKG=$(cd "$HERE/.." && pwd)        # the copied NAC_UNCHAINED folder (installers, tools - not on the NAC "for good")
OUT=$TMPD/nacu-check12-$(date +%Y%m%d-%H%M%S).txt
ID=12-carplay-cover
SYSD=$R/etc/systemd/system
FEAT=$R/opt/nac-unchained/features/$ID
BKP=$R/opt/nac-unchained/backup/$ID
EXP=$R/usr/bin/ExportProtocol
EXP_MD5=30394b984350c23e04e26fe40846b4d1       # stock, 44.07.33.32 dump
EXP_MD5_OURS=45ec41852b5ef3461aa19fa207c74d12  # with our byte only
IAP=$R/usr/lib/libiap.so
IAP_MD5=c3030c073c98c469413db80498e0ca38       # stock, 44.07.33.32 dump
IAP_MD5_OURS=b3870005c4dcb9afabd06f0f1a6e8ef4  # with our byte only
E_AT=0x4930; E_W=18720; E_O=f8245dceed35193091318d42bb65600b; E_N=507b1dccbea282437ad529dd0b53e96d
# >>> 44.06.44.22 (the same instructions at other places of files of other sizes, as in feature 03)
if [ "$(wc -c < "$EXP" 2>/dev/null | tr -d ' ')" = 48528 ]; then
    E_AT=0x56c8; E_W=22200; E_O=322349f25295481fdede713b426868df; E_N=5dca90671e91de5735fde1672559b7b1
    EXP_MD5=e13fac6d66d197c3df691252443c7ee4
    EXP_MD5_OURS=6728bbb7d484b05f13264d9627f5aadb
    IAP_MD5=e3cd8b90f4524439bc3ccaf924275fd2
    IAP_MD5_OURS=2d43fbad0b33d01a09ad3538fac517b7
fi
# <<< 44.06.44.22
SHARED=' (another firmware, or another change)'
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
    elif cmp -s "$1" "$BKP/${1##*/}"; then ok "$1 = as 12 first saw it (the emergency copy)"
    else info "$1: md5 ${m:-none} is neither the stock one of the dump nor ours$SHARED"; fi
}

[ -n "$R" ] || [ "$(id -u)" = 0 ] || { echo "run as root"; exit 1; }
{
echo "NAC UNCHAINED / 12 - traces of feature 12 on this NAC, $(date '+%Y-%m-%d %H:%M:%S') (read-only)"
echo "== files 12 changes (and gives back)"
place "$EXP" "$E_W" "$E_O" "$E_N" "$E_AT"
whole "$EXP" $EXP_MD5 $EXP_MD5_OURS
place "$IAP" 34432 d1b2be185b3ae56be4847ae3aa7d9a47 88d0c68dfadab470348f64d23ba9bfbd 0x8694
whole "$IAP" $IAP_MD5 $IAP_MD5_OURS
echo "== files of its own"
if [ -e "$FEAT" ]; then left "$FEAT is still there (installed$([ -e "$FEAT/DISABLED" ] && echo ", switched off"))"
else ok "$FEAT absent (the feature folder)"; fi
half=$(ls -d "$EXP.nacu12-tmp" "$IAP.nacu12-tmp" "$BKP"/*.part "$BKP"/*.new 2>/dev/null)
if [ -z "$half" ]; then ok "no half-written copy next to any of these files"
else for f in $half; do left "a half-written copy (the power went off in the middle?): $f"; done; fi
if [ -d "$BKP" ]; then
    for f in $(ls -A "$BKP" | grep -v -e '\.part$' -e '\.new$'); do
        same=""
        for g in "$EXP" "$IAP"; do [ "${g##*/}" = "$f" ] && [ -f "$g" ] && cmp -s "$g" "$BKP/$f" && same=" = the file that works now"; done
        kept "$BKP/$f - emergency copy$same (stays by design; harmless)"
    done
else
    ok "$BKP absent (no emergency copies)"
fi
found=$(find "$R/bin" "$R/sbin" "$R/lib" "$R/usr" "$R/etc" "$R/opt" "$R/var" "$R/home/root" 2>/dev/null | grep -v "^$PKG/" |
        grep -E '12-carplay-cover|nacu12-|nacu-check12-' | grep -v -e "^$BKP" -e "^$FEAT" -e '-tmp$')
if [ -z "$found" ]; then ok "no other file with our names in /bin /sbin /lib /usr /etc /opt /var /home/root"
else for f in $found; do left "a file with our name: $f"; done; fi

echo "== running now"
n=0
for f in "$EXP" "$IAP"; do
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
if [ "$LEFT" = 0 ]; then echo "RESULT: no trace of feature 12 (only its emergency copies, kept by design)"
else echo "RESULT: $LEFT trace(s) of feature 12 - see the LEFT lines"; fi
} > "$OUT" 2>&1
cat "$OUT"
if cp "$OUT" "$HERE/" 2>/dev/null; then
    sync; echo "[NAC UNCHAINED/12] report saved next to this script: $HERE/${OUT##*/}"
else
    echo "[NAC UNCHAINED/12] report stays in $OUT"
fi
[ "$LEFT" = 0 ]
