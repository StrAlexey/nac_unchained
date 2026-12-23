#!/bin/sh
# ============================================================================
# NAC UNCHAINED - 10 CarPlay track on the cluster - feature-apply.sh (version 2)
# Idempotent. Run by install.sh and at every boot by nac-unchained.service.
# Version 2 differs from version 1 in ONE value: CarPlay is exported as source 3
# (the iPod one), not 10 (see below). A NAC that has version 1 (state "old" in
# --status) is switched to version 2 in place, by the next run of install.sh or
# by the next boot of the NAC.
#     sh feature-apply.sh            apply / undo according to ./config
#     sh feature-apply.sh --status   only report, change nothing
#     sh feature-apply.sh --check    only check that the places are the known
#                                    ones (exit 0) or not (exit 3); used by
#                                    install.sh before anything is written
# CLUSTER_INFO=1 in ./config applies, 0 undoes; a file named DISABLED next to
# this script undoes everything.
#
# What it changes: 4 instructions in 2 files, all of them or none (a part of
# them alone does nothing useful). CarPlay's "now playing" then goes to the
# instrument cluster the way Android Auto's does (track, album, artist).
#   /usr/lib/ovip/Media/libMediaAppLogic.so.1.0.0, 3 instructions:
#     0x16063c  beq -> nop          CarPlay is no longer skipped when the media
#                                   sources are exported
#     0x129d14  mov lr, #14 -> #12  the export adapter slot of Baidu Carlife
#                                   (key 14) is given to CarPlay (key 12) ...
#     0x129d6c  bl -> bl            ... and is made the Android Auto export
#                                   adapter (CAAExportAdapter), not Carlife's
#   /usr/bin/ExportController, 1 instruction:
#     0x18be8   mov r5, #9 -> #3    CarPlay is exported as source 3, the one of
#                                   an iPod (version 1 used 10, the Android Auto
#                                   one). Why: the DLT log of a real NAC shows
#                                   the track data of a CarPlay iPhone going out
#                                   through the iPod export adapter (device type
#                                   4, key (4,0), export source 3), while the
#                                   cluster was told that source 10 is active -
#                                   so the track never matched the active source.
#                                   Now both are 3.
# Side effect: the cluster may title CarPlay's music "iPod".
# The programs load the files at start-up: reboot.
#
# The way of patching is the one of NAC UNCHAINED feature 03 (version 3.15,
# used on a NAC with 44.07.33.32): every place is checked by the size of the
# file and the md5 of the 32 bytes of code around it; the bytes are written
# into a copy next to the file, the copy is checked and swapped in with mv.
# Only our own bytes are ever written back on undo; a place that is neither
# the stock code nor ours is left alone and reported. No other NAC UNCHAINED
# feature changes these 2 files. The whole-file copies in
# /opt/nac-unchained/backup/10-carplay-cluster-info are for emergencies only.
# NACU_ROOT is only for tests on a PC (empty on the NAC).
# ============================================================================
R=${NACU_ROOT:-}
ID=10-carplay-cluster-info
D=$R/opt/nac-unchained/features/$ID
BKP=$R/opt/nac-unchained/backup/$ID

# binary patches: size, start of the 32-byte window, its md5 in the original
# and patched state, and "offset:new-bytes:original-bytes" per place (as in 03)
MAL=$R/usr/lib/ovip/Media/libMediaAppLogic.so.1.0.0
MAL_SIZE=4602168
MAL_W1=1443376; MAL_O1=c0e407b6519bbc2ce16e4c91cf4ca5a0; MAL_N1=cc7be4208993090d9a09637c3891210a
MAL_S1='1443388:\000\360\040\343:\217\000\000\012'     # 0x16063c: nop (stock: beq - CarPlay skipped)
MAL_W2=1219848; MAL_O2=0daa6043c31a3d389e4bfcf130cab9d6; MAL_N2=38297e2f6056f3e5b1bb1f4f95a3b76d
MAL_S2='1219860:\014\340\240\343:\016\340\240\343'     # 0x129d14: mov lr, #12 (stock: #14)
MAL_W3=1219936; MAL_O3=99f972aa5f5c0426c11d05ffc71cb701; MAL_N3=6944998d64ba6b3e863b14cd41b82a28
MAL_S3='1219948:\147\040\377\353:\034\043\377\353'     # 0x129d6c: bl CAAExportAdapter (stock: bl the Carlife one)
EXC=$R/usr/bin/ExportController
EXC_SIZE=179028
EXC_W1=101340; EXC_O1=98181394ebd05cfb379fe88d7b6ce405; EXC_N1=4a4136a2ff051b5b6d712b47e00d7ebe
EXC_V1=ebe4ec26e9d4e212312aa2aef9050dac                # the window as version 1 left it (mov r5, #10): state "old"
EXC_S1='101352:\003\120\240\343:\011\120\240\343'      # 0x18be8: mov r5, #3 (stock: #9)
# >>> 44.06.44.22 (the same instructions at other places of files of other sizes, as in feature 03)
if [ "$(wc -c < "$MAL" 2>/dev/null | tr -d ' ')" = 4598196 ]; then
    MAL_SIZE=4598196
    MAL_W1=1442428
    MAL_S1='1442440:\000\360\040\343:\217\000\000\012'     # 0x160288
    MAL_W2=1218900; MAL_O2=3bd4bf878037171d2c62739eed098a8a; MAL_N2=58780ae144b7ab7ba85d7271b70f3e60
    MAL_S2='1218912:\014\340\240\343:\016\340\240\343'     # 0x129960
    MAL_W3=1218988; MAL_O3=45bd0fae7d0261a2d9dca9a2d60c6d3d; MAL_N3=cdc6482ea1cf111962aa8add39909627
    MAL_S3='1219000:\212\040\377\353:\074\043\377\353'     # 0x1299b8
fi
if [ "$(wc -c < "$EXC" 2>/dev/null | tr -d ' ')" = 179036 ]; then
    EXC_SIZE=179036
    EXC_W1=101344
    EXC_V1=none                                            # version 1 of this feature never ran on 44.06
    EXC_S1='101356:\003\120\240\343:\011\120\240\343'      # 0x18bec
fi
# <<< 44.06.44.22

CLUSTER_INFO=1
[ -r "$D/config" ] && eval "$(tr -d '\r' < "$D/config")"     # it may have been edited on Windows
DIS=no
if [ -e "$D/DISABLED" ]; then CLUSTER_INFO=0; DIS=yes; fi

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
bin_state() {   # FILE SIZE WIN ORIG NEW [OLD] -> original | patched | old | other | missing
    # old = the code exactly as version 1 of this feature left it (only for the
    # place that changed between the versions); anything else unknown is "other"
    [ -f "$1" ] || { echo missing; return; }
    [ "$(fsize "$1")" = "$2" ] || { echo other; return; }
    w=$(win_md5 "$1" "$3")
    if [ "$w" = "$4" ]; then echo original
    elif [ "$w" = "$5" ]; then echo patched
    elif [ -n "$6" ] && [ "$w" = "$6" ]; then echo old
    else echo other; fi
}
bin_write() {   # FILE SITES new|old WIN EXPECTED-MD5: copy, write our bytes, check, swap in
    t="$1.nacu10-tmp"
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
bin_apply() {   # WANT FILE SIZE WIN ORIG NEW SITES [WHAT [OLD]]
    st=$(bin_state "$2" "$3" "$4" "$5" "$6" "$9")
    if [ "$1" = 1 ]; then
        case "$st" in
            patched) ;;
            original|old)
                # room for a temporary copy of the whole file, and 1 MB more
                need=$(( $3 / 1024 + 1024 ))
                free=$(df -k "$(dirname "$2")" 2>/dev/null | tail -n 1 | awk '{print $(NF-2)}')
                if ! [ "${free:-0}" -gt "$need" ] 2>/dev/null; then fail "less than $need KB free next to $2 - not patched"; return 1; fi
                # the emergency copy is of the stock file: never taken from a file that is already ours (old)
                [ "$st" = old ] || backup "$2" || return 1
                root_rw
                if bin_write "$2" "$7" new "$4" "$6"; then
                    if [ "$st" = old ]; then say "updated $2${8:+ ($8)} from version 1 (reboot to apply)"
                    else say "patched $2${8:+ ($8)} (reboot to apply)"; fi
                else fail "patching $2${8:+ ($8)} failed - file unchanged"; return 1; fi ;;
            missing) fail "$2 not found"; return 1 ;;
            *) fail "$2${8:+ ($8)}: the code at our place is not the known 44.07.33.32 or 44.06.44.22 original (other firmware, or another change there) - not patched"; return 1 ;;
        esac
    elif [ "$st" = patched ] || [ "$st" = old ]; then
        root_rw
        if bin_write "$2" "$7" old "$4" "$5"; then say "restored the original code in $2${8:+ ($8)} (reboot to apply)"
        else fail "restoring $2${8:+ ($8)} failed - left patched"; return 1; fi
    fi
}

# ---- the 4 places in 2 files, all of them or none -----------------------------------
parts() {   # the state of every place: 3 in libMediaAppLogic, 1 in ExportController
    echo "$(bin_state "$MAL" $MAL_SIZE $MAL_W1 $MAL_O1 $MAL_N1) $(bin_state "$MAL" $MAL_SIZE $MAL_W2 $MAL_O2 $MAL_N2)" \
         "$(bin_state "$MAL" $MAL_SIZE $MAL_W3 $MAL_O3 $MAL_N3) $(bin_state "$EXC" $EXC_SIZE $EXC_W1 $EXC_O1 $EXC_N1 $EXC_V1)"
}
grp_state() {   # patched | original | mixed (some places patched, or "old" = version 1) | other | missing
    case " $(parts) " in
        *" missing "*) echo missing ;;
        *" other "*) echo other ;;
        " patched patched patched patched ") echo patched ;;
        " original original original original ") echo original ;;
        *) echo mixed ;;
    esac
}
grp_undo() {   # the original code back at every one of our places that is patched
    bin_apply 0 "$MAL" $MAL_SIZE $MAL_W1 $MAL_O1 $MAL_N1 "$MAL_S1" "CarPlay skipped again"
    bin_apply 0 "$MAL" $MAL_SIZE $MAL_W2 $MAL_O2 $MAL_N2 "$MAL_S2" "Carlife's adapter key"
    bin_apply 0 "$MAL" $MAL_SIZE $MAL_W3 $MAL_O3 $MAL_N3 "$MAL_S3" "Carlife's adapter"
    bin_apply 0 "$EXC" $EXC_SIZE $EXC_W1 $EXC_O1 $EXC_N1 "$EXC_S1" "CarPlay as source 9" $EXC_V1
}
grp_room() {   # before the first write: room for all of it? One place at a time could stop half-way, with no room to undo it
    # libMediaAppLogic: the running program holds the old file until the reboot, so its room does not come back when
    # the first patched copy is swapped in: that copy, the next temporary one, and the emergency copy if there is none yet
    gr=1024
    [ "$(bin_state "$MAL" $MAL_SIZE $MAL_W1 $MAL_O1 $MAL_N1) $(bin_state "$MAL" $MAL_SIZE $MAL_W2 $MAL_O2 $MAL_N2) $(bin_state "$MAL" $MAL_SIZE $MAL_W3 $MAL_O3 $MAL_N3)" = "patched patched patched" ] || {
        gr=$((gr + 2 * (MAL_SIZE / 1024 + 1)))
        [ -f "$BKP/${MAL##*/}" ] || gr=$((gr + MAL_SIZE / 1024 + 1))
    }
    gr=$((gr + 2 * (EXC_SIZE / 1024 + 1)))
    [ -f "$BKP/${EXC##*/}" ] || gr=$((gr + EXC_SIZE / 1024 + 1))
    free=$(df -k "$(dirname "$MAL")" 2>/dev/null | tail -n 1 | awk '{print $(NF-2)}')
    [ "${free:-0}" -gt "$gr" ] 2>/dev/null && return 0
    fail "less than $gr KB free next to $MAL (${free:-0} KB) - not patched"; return 1
}
grp_apply_all() {   # WANT: 1 = all 4 places patched, else none; non-zero = left stock
    [ "$1" = 1 ] || { grp_undo; return 0; }
    case "$(grp_state)" in
        patched) return 0 ;;
        other|missing)
            fail "the 4 places ($(parts)): not the known 44.07.33.32 or 44.06.44.22 original (other firmware, or another change there) - left stock"
            grp_undo; return 1 ;;
    esac
    # original, or mixed (an earlier run stopped half-way): patch what is still original
    grp_room || { grp_undo; return 1; }
    ga_f0=$FAILS
    bin_apply 1 "$MAL" $MAL_SIZE $MAL_W1 $MAL_O1 $MAL_N1 "$MAL_S1" "CarPlay no longer skipped" &&
    bin_apply 1 "$MAL" $MAL_SIZE $MAL_W2 $MAL_O2 $MAL_N2 "$MAL_S2" "adapter key 12" &&
    bin_apply 1 "$MAL" $MAL_SIZE $MAL_W3 $MAL_O3 $MAL_N3 "$MAL_S3" "Android Auto export adapter" &&
    bin_apply 1 "$EXC" $EXC_SIZE $EXC_W1 $EXC_O1 $EXC_N1 "$EXC_S1" "CarPlay as source 3 (iPod)" $EXC_V1
    [ "$(grp_state)" = patched ] && return 0
    [ "$FAILS" = "$ga_f0" ] && fail "not all 4 places got patched"
    say "   left stock: what got patched in this run is undone (all 4 places or none)"
    grp_undo; return 1
}

# ---- --status / --check ----------------------------------------------------------------
if [ "$1" = "--status" ]; then
    echo "$ID status (version 2):"
    echo "  switch: CLUSTER_INFO=$CLUSTER_INFO (DISABLED: $DIS)"
    echo "  4 places (3 in libMediaAppLogic.so.1.0.0, 1 in ExportController): $(grp_state) ($(parts))"
    exit 0
fi
if [ "$1" = "--check" ]; then
    case "$(grp_state)" in
        original|patched|mixed) echo "$ID: the 4 places are the known ones: $(grp_state) ($(parts))"; exit 0 ;;
        *) echo "$ID: !! the 4 places are not the known 44.07.33.32 or 44.06.44.22 ones: $(parts)"; exit 3 ;;
    esac
fi

case "$CLUSTER_INFO" in
    0|1) ;;
    *) fail "CLUSTER_INFO in $D/config must be 0 or 1 (it is \"$CLUSTER_INFO\") - taken as 0"; CLUSTER_INFO=0 ;;
esac
grp_apply_all "$CLUSTER_INFO"

sync
# exit 2 = something asked for in ./config was not applied (see the !! lines);
# install.sh / uninstall.sh report it, boot-apply.sh only logs it
[ "$FAILS" = 0 ] && exit 0
say "$FAILS part(s) not applied - see the lines with !!"
exit 2
