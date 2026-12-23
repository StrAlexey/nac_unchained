#!/bin/sh
# ============================================================================
# NAC UNCHAINED - 12 CarPlay cover - feature-apply.sh (version 1)
# Idempotent. Run by install.sh and at every boot by nac-unchained.service.
#     sh feature-apply.sh            apply / undo according to ./config
#     sh feature-apply.sh --status   only report, change nothing
#     sh feature-apply.sh --check    only check that both places are the known
#                                    ones (exit 0) or not (exit 3); used by
#                                    install.sh before anything is written
# Two independent switches in ./config: CLUSTER_COVER and COVER_FRESH. 1 applies
# its place, 0 undoes it. A file named DISABLED next to this script undoes both.
#
# What it changes: 2 bytes, one in each of 2 files. They remove two separate
# causes of one symptom: the album cover of an iPhone (CarPlay) is not on the
# instrument cluster, and the NAC Music screen shows an old one.
#
# 1. /usr/bin/ExportProtocol   (the program that sends pictures and texts to the
#                               instrument cluster over LVDS)       CLUSTER_COVER
#      0x4930 (VA 0xc930)  beq 0xcb28 -> beq 0xc9f0   byte 0x7c -> 0x2e
#    Its picture handler looks for a "." in the path of the picture. With no "."
#    it logs "Can not find extension" and gives up (return -22); with ".tga" it
#    reads the file as it is; with any other extension it runs
#        /usr/bin/convert -resize 300x300> "<path>" /tmp/picture.tga
#    and sends the result. The cover of an iPhone is a JPEG named
#    /tmp/mms/ipod_<id>/<n>_artwork - the library that makes the name (libiap)
#    puts an empty string where the extension would be - so it never reaches the
#    cluster. The change sends a path with no "." the same way as one with any
#    other extension. Paths WITH a "." take exactly the same way as before.
#
# 2. /usr/lib/libiap.so   (the iAP library of /usr/bin/ipod-player)   COVER_FRESH
#      0x8694 (VA 0x34f48694)  mov r9, #0 -> mov r9, #1      byte 0x00 -> 0x01
#    After a track change the iPhone sends the cover as a file transfer and the
#    library saves it as /tmp/mms/ipod_<id>/<transfer id>_artwork. The media
#    service then asks for the cover a second time and the library answers
#    "using cached artwork <transfer id>". That answer was built with the name of
#    the TRACK, which for CarPlay is 0: <dir>/0_artwork. A file that exists and is
#    not empty is never written again, so 0_artwork kept the first cover of the
#    session and every later answer pointed to it. The instruction at 0x8694 is
#    reached only from that cached answer. It sets the flag that makes the
#    library name the file after the TRANSFER ID - the file the first answer
#    already used, with this cover in it (only when the last download of a cover
#    ended with success; otherwise the library does what it always did). If that
#    file is not there, the library writes it from its cached copy.
#
# Each place also works alone: 1 alone gives the cluster the cover the Music
# screen shows, 2 alone corrects the Music screen. Together the cluster and the
# screen show the cover of the current track. Both take effect after a reboot
# (the export service and the player load them at start-up).
#
# The way of patching is the one of NAC UNCHAINED feature 03 (version 3.15,
# used on a NAC with 44.07.33.32): a place is checked by the size of its file and
# the md5 of the 32 bytes of code around it; the byte is written into a copy next
# to the file, the copy is checked and swapped in with mv. Only our own byte is
# ever written back on undo; a place that is neither the stock code nor ours is
# left alone and reported. The whole-file copies in
# /opt/nac-unchained/backup/12-carplay-cover are for emergencies only.
# NACU_ROOT is only for tests on a PC (empty on the NAC).
# ============================================================================
R=${NACU_ROOT:-}
ID=12-carplay-cover
D=$R/opt/nac-unchained/features/$ID
BKP=$R/opt/nac-unchained/backup/$ID

# binary patch: size, start of the 32-byte window, its md5 in the original and
# patched state, and "offset:new-bytes:original-bytes" (as in 03)
EXP=$R/usr/bin/ExportProtocol
EXP_SIZE=49512
EXP_W1=18720; EXP_O1=f8245dceed35193091318d42bb65600b; EXP_N1=507b1dccbea282437ad529dd0b53e96d
EXP_S1='18736:\056:\174'     # 0x4930: 0x2e (beq 0xc9f0, to the convert branch); stock 0x7c (beq 0xcb28, "Can not find extension")
EXP_AT=0x4930
# >>> 44.06.44.22 (the same instructions at other places of files of other sizes, as in feature 03)
if [ "$(wc -c < "$EXP" 2>/dev/null | tr -d ' ')" = 48528 ]; then
    EXP_SIZE=48528
    EXP_W1=22200; EXP_O1=322349f25295481fdede713b426868df; EXP_N1=5dca90671e91de5735fde1672559b7b1
    EXP_S1='22216:\056:\174'     # 0x56c8: beq 0xd788 (stock beq 0xd8c0)
    EXP_AT=0x56c8
fi
# <<< 44.06.44.22
IAP=$R/usr/lib/libiap.so
IAP_SIZE=110312
IAP_W1=34432; IAP_O1=d1b2be185b3ae56be4847ae3aa7d9a47; IAP_N1=88d0c68dfadab470348f64d23ba9bfbd
IAP_S1='34452:\001:\000'     # 0x8694: mov r9,#1 (the cached answer is named by the transfer id); stock mov r9,#0 (named by the track = 0_artwork)

CLUSTER_COVER=1
COVER_FRESH=1
[ -r "$D/config" ] && eval "$(tr -d '\r' < "$D/config")"     # it may have been edited on Windows
DIS=no
if [ -e "$D/DISABLED" ]; then CLUSTER_COVER=0; COVER_FRESH=0; DIS=yes; fi

say() { echo "$ID: $*"; }
fail() { echo "$ID: !! $*"; FAILS=$((FAILS + 1)); }   # a requested part was not applied
ROOT_RW=0; FAILS=0
root_rw() { [ "$ROOT_RW" = 1 ] || { mount -o remount,rw / 2>/dev/null; ROOT_RW=1; }; }
backup() {   # emergency copy of the file as first seen, whole or none; non-zero = could not save it
    b="$BKP/$(basename "$1")"
    [ -f "$b" ] && return 0
    root_rw; mkdir -p "$BKP" && cp -p "$1" "$b.part" && cmp -s "$1" "$b.part" && sync && mv -f "$b.part" "$b" && return 0
    rm -f "$b.part"; rmdir "$BKP" 2>/dev/null
    fail "cannot save a copy of $1 - left unchanged"; return 1
}

# ---- binary helpers (as in feature 03) ---------------------------------------------
win_md5() { dd if="$1" bs=1 skip="$2" count=32 2>/dev/null | md5sum | cut -d' ' -f1; }
fsize()   { wc -c < "$1" 2>/dev/null | tr -d ' '; }
bin_state() {   # FILE SIZE WIN ORIG NEW -> original | patched | other | missing
    [ -f "$1" ] || { echo missing; return; }
    [ "$(fsize "$1")" = "$2" ] || { echo other; return; }
    w=$(win_md5 "$1" "$3")
    if [ "$w" = "$4" ]; then echo original
    elif [ "$w" = "$5" ]; then echo patched
    else echo other; fi
}
bin_write() {   # FILE SITES new|old WIN EXPECTED-MD5: copy, write our bytes, check, swap in
    t="$1.nacu12-tmp"
    cp -p "$1" "$t" || { rm -f "$t"; say "   cannot make a temporary copy next to $1 (read-only or full?)"; return 1; }
    for s in $2; do
        o=${s%%:*}; rest=${s#*:}
        if [ "$3" = new ]; then b=${rest%%:*}; else b=${rest#*:}; fi
        # BusyBox 1.21.1 dd has no conv=notrunc, and of= with seek= cuts the
        # file there. So no of=: dd writes to its stdout, which is the copy
        # opened read-write (1<>, never truncated), after seeking to the offset.
        printf "$b" | dd bs=1 seek="$o" 1<>"$t" 2>/dev/null
    done
    if [ "$(win_md5 "$t" "$4")" = "$5" ] && [ "$(fsize "$t")" = "$(fsize "$1")" ]; then
        # byte for byte the emergency copy (made with cp -p) again: also its time, as stock (as 05 does)
        if [ "$3" = old ] && cmp -s "$BKP/${1##*/}" "$t"; then touch -r "$BKP/${1##*/}" "$t" 2>/dev/null; fi
        sync; mv -f "$t" "$1" && return 0
        rm -f "$t"; say "   cannot swap the patched copy in for $1"; return 1
    fi
    rm -f "$t"; say "   the new bytes did not land in the temporary copy of $1"; return 1
}
bin_apply() {   # WANT FILE SIZE WIN ORIG NEW SITES [WHAT]
    st=$(bin_state "$2" "$3" "$4" "$5" "$6")
    if [ "$1" = 1 ]; then
        case "$st" in
            patched) ;;
            original)
                # room for a temporary copy of the whole file, and 1 MB more
                need=$(( $3 / 1024 + 1024 ))
                free=$(df -k "$(dirname "$2")" 2>/dev/null | tail -n 1 | awk '{print $(NF-2)}')
                if ! [ "${free:-0}" -gt "$need" ] 2>/dev/null; then fail "less than $need KB free next to $2 - not patched"; return 1; fi
                backup "$2" || return 1
                root_rw
                if bin_write "$2" "$7" new "$4" "$6"; then say "patched $2${8:+ ($8)} (reboot to apply)"
                else fail "patching $2${8:+ ($8)} failed - file unchanged"; return 1; fi ;;
            missing) fail "$2 not found"; return 1 ;;
            *) fail "$2${8:+ ($8)}: the code at our place is not the known 44.07.33.32 or 44.06.44.22 original (other firmware, or another change there) - not patched"; return 1 ;;
        esac
    elif [ "$st" = patched ]; then
        root_rw
        if bin_write "$2" "$7" old "$4" "$5"; then say "restored the original code in $2${8:+ ($8)} (reboot to apply)"
        else fail "restoring $2${8:+ ($8)} failed - left patched"; return 1; fi
    fi
}

# ---- the two places (independent: each has its own switch) -----------------------------
st1() { bin_state "$EXP" $EXP_SIZE $EXP_W1 $EXP_O1 $EXP_N1; }
st2() { bin_state "$IAP" $IAP_SIZE $IAP_W1 $IAP_O1 $IAP_N1; }

# ---- --status / --check ----------------------------------------------------------------
if [ "$1" = "--status" ]; then
    echo "$ID status (version 1):"
    echo "  switches: CLUSTER_COVER=$CLUSTER_COVER COVER_FRESH=$COVER_FRESH (DISABLED: $DIS)"
    echo "  ExportProtocol, the place $EXP_AT (cover to the cluster): $(st1)"
    echo "  libiap.so, the place 0x8694 (current cover, not 0_artwork): $(st2)"
    exit 0
fi
if [ "$1" = "--check" ]; then
    ck1=$(st1); ck2=$(st2)
    case "$ck1 $ck2" in
        "original original"|"original patched"|"patched original"|"patched patched")
            echo "$ID: the 2 places are the known ones: ExportProtocol $ck1, libiap.so $ck2"; exit 0 ;;
        *) echo "$ID: !! the 2 places are not the known 44.07.33.32 or 44.06.44.22 ones: ExportProtocol $ck1, libiap.so $ck2"; exit 3 ;;
    esac
fi

case "$CLUSTER_COVER" in
    0|1) ;;
    *) fail "CLUSTER_COVER in $D/config must be 0 or 1 (it is \"$CLUSTER_COVER\") - taken as 0"; CLUSTER_COVER=0 ;;
esac
case "$COVER_FRESH" in
    0|1) ;;
    *) fail "COVER_FRESH in $D/config must be 0 or 1 (it is \"$COVER_FRESH\") - taken as 0"; COVER_FRESH=0 ;;
esac
# independent: one that cannot be done does not stop the other
bin_apply "$CLUSTER_COVER" "$EXP" $EXP_SIZE $EXP_W1 $EXP_O1 $EXP_N1 "$EXP_S1" "cover without extension goes to convert"
bin_apply "$COVER_FRESH" "$IAP" $IAP_SIZE $IAP_W1 $IAP_O1 $IAP_N1 "$IAP_S1" "cached cover answer is named by the transfer id"

sync
# exit 2 = something asked for in ./config was not applied (see the !! lines);
# install.sh / uninstall.sh report it, boot-apply.sh only logs it
[ "$FAILS" = 0 ] && exit 0
say "$FAILS part(s) not applied - see the lines with !!"
exit 2
