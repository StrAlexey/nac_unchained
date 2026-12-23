#!/bin/sh
# ============================================================================
# NAC UNCHAINED - 10 CarPlay track on the cluster - check-clean.sh
# READ-ONLY: does feature 10 leave anything on this NAC? Run as root after
# uninstall.sh and a reboot (or any time - it only reports):
#     sh 10_CarPlay_Cluster_Info/check-clean.sh
# - files 10 changes and gives back: our place(s) (md5 of the 32 bytes there)
#   and each file as a whole against the dump of its firmware; mode and owner
#   against the emergency copies;
# - files of its own: the feature folder, half-written copies, any other file
#   with our names in /bin /sbin /lib /usr /etc /opt /var /home/root;
# - running now: programs that still run with a file 10 has changed or given
#   back since they started;
# - kept by design (like the backups of every NAC UNCHAINED feature): the
#   emergency copies in /opt/nac-unchained/backup/10-carplay-cluster-info.
# Lines: OK / LEFT (a trace of 10) / KEPT (by design) / INFO.
# Report: nacu-check10-<time>.txt next to this script. Exit code: 0 = no trace.
# NACU_ROOT / NACU_TMP are only for tests on a PC (empty on the NAC).
# ============================================================================
R=${NACU_ROOT:-}
TMPD=${NACU_TMP:-/tmp}
HERE=$(cd "$(dirname "$0")" && pwd)
PKG=$(cd "$HERE/.." && pwd)        # the copied NAC_UNCHAINED folder (installers, tools - not on the NAC "for good")
OUT=$TMPD/nacu-check10-$(date +%Y%m%d-%H%M%S).txt
ID=10-carplay-cluster-info
SYSD=$R/etc/systemd/system
FEAT=$R/opt/nac-unchained/features/$ID
BKP=$R/opt/nac-unchained/backup/$ID
MAL=$R/usr/lib/ovip/Media/libMediaAppLogic.so.1.0.0
MAL_MD5=4ab8771d576a698446ff72fd02a44711      # stock, 44.07.33.32 dump
MAL_MD5_OURS=6917eba8e42a02a847b7dfe8287989c4 # with our 3 places
EXC=$R/usr/bin/ExportController
EXC_MD5=d74c097dc718c89786f5826bbf99cb6b      # stock
EXC_MD5_OURS=e315c3caebf7d48b424a758ccdb54b08 # with our place (version 2: source 3)
EXC_MD5_V1=9214814b5207cced78935f714841e234   # with our place as version 1 left it (source 10)
P1=1443376; P1O=c0e407b6519bbc2ce16e4c91cf4ca5a0; P1N=cc7be4208993090d9a09637c3891210a; P1AT=0x16063c
P2=1219848; P2O=0daa6043c31a3d389e4bfcf130cab9d6; P2N=38297e2f6056f3e5b1bb1f4f95a3b76d; P2AT=0x129d14
P3=1219936; P3O=99f972aa5f5c0426c11d05ffc71cb701; P3N=6944998d64ba6b3e863b14cd41b82a28; P3AT=0x129d6c
P4=101340; P4O=98181394ebd05cfb379fe88d7b6ce405; P4N=4a4136a2ff051b5b6d712b47e00d7ebe; P4AT=0x18be8; P4V1=ebe4ec26e9d4e212312aa2aef9050dac
# >>> 44.06.44.22 (the same instructions at other places of files of other sizes, as in feature 03)
if [ "$(wc -c < "$MAL" 2>/dev/null | tr -d ' ')" = 4598196 ]; then
    P1=1442428; P1O=c0e407b6519bbc2ce16e4c91cf4ca5a0; P1N=cc7be4208993090d9a09637c3891210a; P1AT=0x160288
    P2=1218900; P2O=3bd4bf878037171d2c62739eed098a8a; P2N=58780ae144b7ab7ba85d7271b70f3e60; P2AT=0x129960
    P3=1218988; P3O=45bd0fae7d0261a2d9dca9a2d60c6d3d; P3N=cdc6482ea1cf111962aa8add39909627; P3AT=0x1299b8
    MAL_MD5=460a0d98639ba3ed9a6a3da7f352efa4
    MAL_MD5_OURS=178f216536e4b0de8948d29d053e589f
fi
if [ "$(wc -c < "$EXC" 2>/dev/null | tr -d ' ')" = 179036 ]; then
    P4=101344; P4AT=0x18bec; P4V1=none
    EXC_MD5=a25498f6356cc94746f7ac9f9f9f754a
    EXC_MD5_OURS=cc3975a51b770ecf3e0e0dadcbbdac53
    EXC_MD5_V1=none
fi
# <<< 44.06.44.22
SHARED=' (no other NAC UNCHAINED feature changes it)'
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
    elif cmp -s "$1" "$BKP/${1##*/}"; then ok "$1 = as 10 first saw it (the emergency copy)"
    else info "$1: md5 ${m:-none} is neither the stock one of the dump nor ours$SHARED"; fi
}

[ -n "$R" ] || [ "$(id -u)" = 0 ] || { echo "run as root"; exit 1; }
{
echo "NAC UNCHAINED / 10 - traces of feature 10 on this NAC, $(date '+%Y-%m-%d %H:%M:%S') (read-only)"
echo "== files 10 changes (and gives back)"
place "$MAL" "$P1" "$P1O" "$P1N" "$P1AT"
place "$MAL" "$P2" "$P2O" "$P2N" "$P2AT"
place "$MAL" "$P3" "$P3O" "$P3N" "$P3AT"
place "$EXC" "$P4" "$P4O" "$P4N" "$P4AT" "$P4V1"
whole "$MAL" $MAL_MD5 $MAL_MD5_OURS
whole "$EXC" $EXC_MD5 $EXC_MD5_OURS $EXC_MD5_V1
echo "== files of its own"
if [ -e "$FEAT" ]; then left "$FEAT is still there (installed$([ -e "$FEAT/DISABLED" ] && echo ", switched off"))"
else ok "$FEAT absent (the feature folder)"; fi
half=$(ls -d "$MAL.nacu10-tmp" "$EXC.nacu10-tmp" "$BKP"/*.part "$BKP"/*.new 2>/dev/null)
if [ -z "$half" ]; then ok "no half-written copy next to any of these files"
else for f in $half; do left "a half-written copy (the power went off in the middle?): $f"; done; fi
if [ -d "$BKP" ]; then
    for f in $(ls -A "$BKP" | grep -v -e '\.part$' -e '\.new$'); do
        same=""
        for g in "$MAL" "$EXC"; do [ "${g##*/}" = "$f" ] && [ -f "$g" ] && cmp -s "$g" "$BKP/$f" && same=" = the file that works now"; done
        kept "$BKP/$f - emergency copy$same (stays by design; harmless)"
    done
else
    ok "$BKP absent (no emergency copies)"
fi
found=$(find "$R/bin" "$R/sbin" "$R/lib" "$R/usr" "$R/etc" "$R/opt" "$R/var" "$R/home/root" 2>/dev/null | grep -v "^$PKG/" |
        grep -E '10-carplay-cluster-info|nacu10-|nacu-check10-' | grep -v -e "^$BKP" -e "^$FEAT" -e '-tmp$')
if [ -z "$found" ]; then ok "no other file with our names in /bin /sbin /lib /usr /etc /opt /var /home/root"
else for f in $found; do left "a file with our name: $f"; done; fi

echo "== running now"
n=0
for f in "$MAL" "$EXC"; do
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
if [ "$LEFT" = 0 ]; then echo "RESULT: no trace of feature 10 (only its emergency copies, kept by design)"
else echo "RESULT: $LEFT trace(s) of feature 10 - see the LEFT lines"; fi
} > "$OUT" 2>&1
cat "$OUT"
if cp "$OUT" "$HERE/" 2>/dev/null; then
    sync; echo "[NAC UNCHAINED/10] report saved next to this script: $HERE/${OUT##*/}"
else
    echo "[NAC UNCHAINED/10] report stays in $OUT"
fi
[ "$LEFT" = 0 ]
