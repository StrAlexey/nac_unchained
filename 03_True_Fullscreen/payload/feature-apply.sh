#!/bin/sh
# ============================================================================
# NAC UNCHAINED - 03 True fullscreen - feature-apply.sh (version 3.18, 24.12:
# CARPLAY_BWB_OFF - the video decoder of CarPlay without the "BWB" block of the
# video chip, for purple or green blocks over the map; with it at 0 nothing on
# the NAC differs from 3.17;
# version 3.17, 24.12:
# AA_LOW_RES and CARPLAY_LOW_RES - a smaller frame for a phone that lags,
# in Android Auto and in CarPlay - and CARPLAY_WIDTH - 1912 for a screen that
# shows CarPlay 8 pixels too far to the right; with none of the three changed
# the files are those of 3.16;
# version 3.16, 23.12:
# firmware 44.07.05.22 (its files have the sizes and places of 44.07.33.32) and 44.02.16.52
# (one more row: the Android Auto program);
# version 3.15, 22.12:
# 3.14, after a full review - a file is written whole or not at all, what could
# not be written is said, and no picture is left wide without what belongs to
# it - and the emergency copy is on the disk before its file is changed)
# Idempotent. Run by install.sh and at every boot by nac-unchained.service.
#     sh feature-apply.sh            apply / undo according to ./config
#     sh feature-apply.sh --status   only report, change nothing
# Every part has a switch in ./config (1 = apply, 0 = undo); a file named
# DISABLED next to this script undoes everything.
#
#  AA_CFG     /home/root/cfg (this feature's own file) - hidden Android Auto
#             video config read by libAndroidAutoAppLogic, only with the line
#             readFromFile=true: 1080p frame, phone draws 1920x720 in the middle.
#  AA_LOW_RES 0 or 1: which of our two files becomes /home/root/cfg, ./cfg
#             (1080p) or ./cfg720 (a 720p frame, the phone draws 1280x480 in its
#             middle, shown one and a half times as large: the same 1920x720).
#             With 720p one more instruction of libAAutoHMILib: it moves the
#             picture up by half of heigthMargin, 120, which is a number of the
#             frame, not of the screen; ours moves it by 180, right for both.
#             It is there only as long as a cfg of ours says 720p.
#  PATCH_AAP  /usr/bin/conn_AndroidAutoProjection.out, 2 instructions:
#             CGraphic::onSetVideoParams has no 1080p case; its default case
#             crops the frame as if it were 800x480. Patched: 1920 / 1088.
#  PATCH_HMI  /usr/lib/ovip/AAuto/libAAutoHMILib.so.1.0.0, 1 instruction:
#             the picture was placed at x = 320. Patched: x = 0. Only together
#             with PATCH_AAP: the stock picture, 1280 px wide, belongs at 320.
#             These three go together: with any of them 0 or not applied,
#             Android Auto stays stock (PATCH_AAP alone changes nothing).
#  SIDEBARS   the NAC side panels hide while the Android Auto picture is on
#             screen and let touches through to it: a marked block in their QML
#             + nacu-projection-watch.service. An older version of our block is
#             replaced by the current one (still only between our marks).
#  CARPLAY_FULLSCREEN  CarPlay across the whole screen too (needs SIDEBARS, and
#             every side panel there able to hide):
#             /usr/lib/ovip/Conn/libCarPlayAL.so.1.0.0, 3 instructions: the
#             iPhone is told the screen is 1920 px wide (stock: 1200) and
#             245 / 292 mm wide (stock: 153 / 183 mm, screen types 4 / 5), so
#             the icons keep their size;
#             /usr/share/ovip/CarPlayHMILib/libCarPlayHMILib.so.1.0.0, 4
#             instructions: the picture at x = 0, 1920 px wide (stock: 1200 px
#             at x = 40 inside the 1280 px middle area).
#             The 4 places are patched all together or not at all (half of them
#             would stretch or squeeze the picture). While they are, the file
#             carplay-on next to this script tells the watcher to follow
#             CarPlay too: the panels hide while the CarPlay picture is on screen,
#             and over it (the NAC menu after three fingers) they draw a copy of
#             the NAC background. The CarPlay service takes the screen size only
#             when it starts: reboot.
#  CARPLAY_LOW_RES  0 or 1: the frame the iPhone draws, 1920x720 or 1280x480 -
#             less than half the pixels, for an iPhone that lags. The NAC shows
#             either one at the same place and size, and touches fit either:
#             their range is the size the iPhone was told. The first of the 4
#             places in another form: three instructions there give the width
#             and the height (by default one gives the width, the height stays
#             the stock 720). Counts with CARPLAY_FULLSCREEN=1 only.
#  CARPLAY_WIDTH  1920 or 1912: how wide that picture is on the screen (the
#             frame the iPhone draws does not change with it). 1912 is for a
#             screen that shows everything 8 px too far to the right and so
#             cuts off its right edge. The same 4 instructions of the last
#             place, two of them with another number. Counts with
#             CARPLAY_FULLSCREEN=1 only.
#  CARPLAY_BWB_OFF  0 or 1: 1 = the CarPlay service loads ./libnacu03cpvpu.so, which
#             takes the "BWB" block of the video chip (VPU) away from its video
#             decoder. That block can hang the VPU on some streams: the picture
#             stands for 2-3 seconds, then what moves in it (the map of Waze) is
#             covered with blocks for a while. CarPlay only: /usr/lib/libvpu.so.4,
#             which Android Auto uses too, is not changed, only checked - our
#             library knows the code of that one version. Our part of the shared
#             LD_PRELOAD list: ./preload/oip-pi-dipo.service; the framework's
#             preload-sync.sh writes the one drop-in for all features
#             (/etc/systemd/system/oip-pi-dipo.service.d/zz-nacu-preload.conf).
#             Does not depend on CARPLAY_FULLSCREEN. Counts from the next start of
#             the CarPlay service: reboot. What the library did: /tmp/nacu03-cpvpu.log
#
# Independence rules (NAC UNCHAINED README): shared system files are changed
# only at the smallest scale and undone only there - binaries byte by byte at
# our own places, checked by a signature of the 32 bytes of code around them;
# QML/ini by our own marked block or one exact line. A file never gets a stock
# or saved text back as a whole, so other features' changes in it survive.
# How it is written: the changed text goes into a copy next to the file, is
# checked there and takes the file's place - never half of it (power loss, a
# full or read-only partition). sync before every such swap: the emergency copy
# is in /opt, another partition than the file, and nothing else would see to it
# that the copy is written first (after a power loss it could be empty).
# The whole-file copies in /opt/nac-unchained/backup/03-fullscreen are for
# emergencies only.
# NACU_ROOT / NACU_TMP are only for tests on a PC (empty on the NAC).
# ============================================================================
R=${NACU_ROOT:-}
T=${NACU_TMP:-/tmp}
ID=03-fullscreen
D=$R/opt/nac-unchained/features/$ID
BKP=$R/opt/nac-unchained/backup/$ID
CFG=$R/home/root/cfg
FLAG=$T/nacu-projection
MARK=$T/nacu03-aa              # version 3.3 leftover, only removed
WLOG=$T/nacu-projection.log
UI=$R/mnt/mmc_ovip/media/datastore/ui/HMIApplications
SB=$UI/UIFramework/UIFwkApplications/HMIInternalApplication/qml/StatusBar
SB_FILES="LWHDScreenUILogicZ5.qml RWHDScreenUILogicZ5.qml LWHDScreenUILogicZ5_DS.qml RWHDScreenUILogicZ5_DS.qml"
SB_ANCHOR='^[[:space:]]*id:[[:space:]]*id[LR]WHDScreenUILogicZ5[[:space:]]*$'
UNIT=nacu-projection-watch.service
UNIT_DST=$R/etc/systemd/system/$UNIT
UNIT_WANTS=$R/etc/systemd/system/basic.target.wants/$UNIT            # since 3.9: started seconds after power-on
UNIT_WANTS_OLD=$R/etc/systemd/system/multi-user.target.wants/$UNIT   # versions up to 3.8, only removed
B_MARK=">>> NACU $ID"
E_MARK="<<< NACU $ID"

# binary patches: size, start of the 32-byte signature window, its md5 in the
# original and patched state, and "offset:new-bytes:original-bytes" per place
AAP=$R/usr/bin/conn_AndroidAutoProjection.out
AAP_SIZE=758708; AAP_WIN=454744
AAP_ORIG=5126b4b61b1b648056fac2fc41100ca6; AAP_NEW=1a3094829c4efc9922b07f26d2e32f12
AAP_SITES='454756:\104\236\146\342:\036\236\146\342 454760:\170\176\147\342:\062\176\147\342'
HMIL=$R/usr/lib/ovip/AAuto/libAAutoHMILib.so.1.0.0
HMIL_SIZE=518940; HMIL_WIN=235768
HMIL_ORIG=c9c64ab962286ccf9018dc844462649f; HMIL_NEW=bfc3fa2de7b45a55cdd91fda98a12666
HMIL_SITES='235780:\007\160\240\341:\002\160\207\340'
# ... and for a 720p frame its second place: mov lr, #180 (stock: mov lr, r6, lsr #1 - half of heigthMargin)
HMIL_YWIN=256868; HMIL_YORIG=cc61b64dbeaf5a18d4539d79d66be63e; HMIL_YNEW=e12bccc69ea186afda5a15cdeede1e4f
HMIL_YSITES='256876:\264\340\240\343:\246\340\240\341'
# CarPlay: 3 places in libCarPlayAL, each with its own window, and 1 window
# with 4 instructions in libCarPlayHMILib
CPAL=$R/usr/lib/ovip/Conn/libCarPlayAL.so.1.0.0
CPAL_SIZE=1374068
CPAL_W1=332948; CPAL_O1=e5d27e65d0a46c7818562a546b17e64d; CPAL_N1=2a32daf590ccfd7f69af2ec2efeb1598
# configureDipo: mov r0, #1920 (stock #1200); the two instructions after it as they are - named for the way back from
# CARPLAY_LOW_RES=1, which has other ones there
CPAL_S1='332960:\170\016\240\343:\113\016\240\343 332964:\264\012\204\345:\264\012\204\345 332968:\107\377\377\352:\107\377\377\352'
# CARPLAY_LOW_RES=1: mov r0, #1280 / mov r1, #480 / b past the loading of the height (stock: mov r0, #1200 /
# str r0, [r4, #2740] / b to it) -> the iPhone is told 1280x480; for screen types 4 and 5 only, like the 1920
CPAL_LOW=e5b1ea2b029acaa7a3d6d27874772af3
CPAL_SLOW='332960:\005\014\240\343:\113\016\240\343 332964:\036\036\240\343:\264\012\204\345 332968:\110\377\377\352:\107\377\377\352'
CPAL_W2=612516; CPAL_O2=510e6bb632343a0900f1d69e84cc83ea; CPAL_N2=bb7017ceed213a19e6699a0cd1c4b678
CPAL_S2='612528:\111\217\240\343:\267\200\240\343'     # setScreenType, type 5: mov r8, #292 (stock #183 mm)
CPAL_W3=615740; CPAL_O3=b7c69966079da3d73f749ebb693fa901; CPAL_N3=4af6eb24c9bf416b71d16a779143ea78
CPAL_S3='615752:\365\200\240\343:\231\200\240\343'     # setScreenType, type 4: mov r8, #245 (stock #153 mm)
CPHL=$R/usr/share/ovip/CarPlayHMILib/libCarPlayHMILib.so.1.0.0
CPHL_SIZE=546588; CPHL_WIN=146200
CPHL_ORIG=bd06652e40291c26467e8f513e542d6f; CPHL_NEW=ddd85faa476a756b5a311e76cac4fab2
# HMIAdaptor::initialize: movne r6, #640 / add r1, r5, r6 / mov r0, r6, asr #1 / rsb r0, r0, #0
# (stock: movne r6, #80 / rsb r1, r6, r5 / moveq r0, r6 / movne r0, #40) -> x = 0, 1920 px
CPHL_SITES='146208:\240\157\240\023:\120\140\240\023 146212:\006\020\205\340:\005\020\146\340 146220:\306\000\240\341:\006\000\240\001 146224:\000\000\140\342:\050\000\240\023'
# CARPLAY_WIDTH=1912: movne r6, #632 and mov r0, #320 instead - x = 0, 1912 px
CPHL_1912=728fcb6d9bfa2c3f16eb377be682e393
CPHL_S1912='146208:\236\157\240\023:\120\140\240\023 146212:\006\020\205\340:\005\020\146\340 146220:\120\017\240\343:\006\000\240\001 146224:\000\000\140\342:\050\000\240\023'
# firmware 44.06.44.22 (18.12): the same original and new instructions at other places of files of
# other sizes - each file's row is chosen by its size; bin_state checks size and window again, so a
# file of neither size stays "other". libCarPlayHMILib is the same there, and so is the window of
# libCarPlayAL's first place (only W2 and W3 hold a branch whose distance changed).
if [ "$(wc -c < "$AAP" 2>/dev/null | tr -d ' ')" = 758012 ]; then
    AAP_SIZE=758012; AAP_WIN=454720
    AAP_SITES='454732:\104\236\146\342:\036\236\146\342 454736:\170\176\147\342:\062\176\147\342'
fi
# 44.02.16.52: this file has a third size, the instructions are at the places of 44.06.44.22; its other three
# files have the sizes and places of 44.06.44.22, all four of 44.07.05.22 those of 44.07.33.32 - no rows of their own
if [ "$(wc -c < "$AAP" 2>/dev/null | tr -d ' ')" = 758684 ]; then
    AAP_SIZE=758684; AAP_WIN=454720
    AAP_SITES='454732:\104\236\146\342:\036\236\146\342 454736:\170\176\147\342:\062\176\147\342'
fi
if [ "$(wc -c < "$HMIL" 2>/dev/null | tr -d ' ')" = 518808 ]; then
    HMIL_SIZE=518808; HMIL_WIN=235720
    HMIL_SITES='235732:\007\160\240\341:\002\160\207\340'
    HMIL_YWIN=256820; HMIL_YSITES='256828:\264\340\240\343:\246\340\240\341'
fi
if [ "$(wc -c < "$CPAL" 2>/dev/null | tr -d ' ')" = 1374060 ]; then
    CPAL_SIZE=1374060
    CPAL_W2=612508; CPAL_O2=bb6b4fa8fa24b9673fbdf347f0bde8dc; CPAL_N2=06a0fd4184375212fdec7c0f115a8ee3
    CPAL_S2='612520:\111\217\240\343:\267\200\240\343'
    CPAL_W3=615732; CPAL_O3=c9473527f57b887c25008017d9cb5bf0; CPAL_N3=52eb87edbf1dc82df55256616147721a
    CPAL_S3='615744:\365\200\240\343:\231\200\240\343'
fi
# CARPLAY_BWB_OFF=1: our library in the CarPlay service; the libvpu.so.4 it is made for (the same file in all
# four firmwares) is told by its size and the 32 bytes around the place where it switches BWB on
CPUNIT=oip-pi-dipo.service
BWBNAME=libnacu03cpvpu.so
BWBLIB=/opt/nac-unchained/features/$ID/$BWBNAME      # as the service sees it
BWBPART=$D/preload/$CPUNIT
BWBLIST=$R/etc/systemd/system/$CPUNIT.d/zz-nacu-preload.conf
BWBLOG=$T/nacu03-cpvpu.log
SYNC=$R/opt/nac-unchained/preload-sync.sh
VPU=$R/usr/lib/libvpu.so.4
VPU_SIZE=94644; VPU_WIN=60660; VPU_ORIG=e8a4422670b044e1998ab7b227ff51a2
CPMARK=$D/carplay-on           # "the CarPlay part is applied" - read by the watcher at its start

# version 2 / early version 3 leftovers (undone line by line, always)
AREAS=$R/usr/share/ovip/ScreenManager/ScreenAreas.ini
V2_QML="$UI/AAuto/qml/AAutoHMILib/INTERNET_0033SkinLogic.qml $UI/CarPlay/qml/CarPlayHMILib/INTERNET_0008SkinLogic.qml $UI/CarPlay/qml/CarPlayHMILib/INTERNET_6003SkinLogic.qml"
V2_L1='    // NACU-FULLSCREEN: whole screen width (stock Screen keeps 320 px on each side on WHD)'
V3D_L1='    // NACU-FULLSCREEN (NAC UNCHAINED 03): this side panel is hidden while the'

AA_CFG=1; PATCH_AAP=1; PATCH_HMI=1; SIDEBARS=1; CARPLAY_FULLSCREEN=1   # a config of 3.4 has no CarPlay line: on
AA_LOW_RES=0; CARPLAY_LOW_RES=0; CARPLAY_WIDTH=1920                    # a config up to 3.16 has none of them
CARPLAY_BWB_OFF=0                                                      # ... and one up to 3.17 not this one
# without carriage returns: in a config edited on Windows every "1" carries one and is not 1 (up to 3.13 that undid all of 03)
[ -r "$D/config" ] && eval "$(tr -d '\r' < "$D/config")"
DIS=no
if [ -e "$D/DISABLED" ]; then AA_CFG=0; PATCH_AAP=0; PATCH_HMI=0; SIDEBARS=0; CARPLAY_FULLSCREEN=0; CARPLAY_BWB_OFF=0; DIS=yes; fi
[ "$AA_CFG" = 1 ] || { PATCH_HMI=0; SIDEBARS=0; }
BADWORDS=""                    # a value that is none of the two: the default, and said
case "$AA_LOW_RES" in
    0|1) ;;
    *) BADWORDS="AA_LOW_RES=$AA_LOW_RES is not 0 or 1 - 0 is used"; AA_LOW_RES=0 ;;
esac
case "$CARPLAY_LOW_RES" in
    0|1) ;;
    *) BADWORDS="$BADWORDS${BADWORDS:+; }CARPLAY_LOW_RES=$CARPLAY_LOW_RES is not 0 or 1 - 0 is used"; CARPLAY_LOW_RES=0 ;;
esac
case "$CARPLAY_WIDTH" in
    1920|1912) ;;
    *) BADWORDS="$BADWORDS${BADWORDS:+; }CARPLAY_WIDTH=$CARPLAY_WIDTH is not 1920 or 1912 - 1920 is used"; CARPLAY_WIDTH=1920 ;;
esac
case "$CARPLAY_BWB_OFF" in
    0|1) ;;
    *) BADWORDS="$BADWORDS${BADWORDS:+; }CARPLAY_BWB_OFF=$CARPLAY_BWB_OFF is not 0 or 1 - 0 is used"; CARPLAY_BWB_OFF=0 ;;
esac
AA_SRC=$D/cfg; [ "$AA_LOW_RES" = 1 ] && AA_SRC=$D/cfg720
CPAL_ALT=$CPAL_LOW; CP_FRAME=1920x720; CP_ALTFRAME=1280x480      # the state of the other frame: ours too, to be changed or undone
if [ "$CARPLAY_LOW_RES" = 1 ]; then CPAL_ALT=$CPAL_N1; CPAL_N1=$CPAL_LOW; CPAL_S1=$CPAL_SLOW; CP_FRAME=1280x480; CP_ALTFRAME=1920x720; fi
CPHL_ALT=$CPHL_1912; CP_ALTWIDTH=1912      # ... and of the other width
if [ "$CARPLAY_WIDTH" = 1912 ]; then CPHL_ALT=$CPHL_NEW; CP_ALTWIDTH=1920; CPHL_NEW=$CPHL_1912; CPHL_SITES=$CPHL_S1912; fi

say() { echo "$ID: $*"; }
fail() { echo "$ID: !! $*"; FAILS=$((FAILS + 1)); }   # a requested part was not applied
ROOT_RW=0; MMC_RW=0; MMC_BACK_RO=0; RELOAD=0; RESTART_W=0; FAILS=0
root_rw() { [ "$ROOT_RW" = 1 ] || { mount -o remount,rw / 2>/dev/null; ROOT_RW=1; }; }
mmc_is_ro() { awk '$2 == "/mnt/mmc_ovip" { n = split($4, o, ","); for (i = 1; i <= n; i++) if (o[i] == "ro") r = 1 } END { exit !r }' /proc/mounts 2>/dev/null; }
mmc_rw() {   # remount rw; put it back to ro at the end only if it was ro before
    [ "$MMC_RW" = 1 ] && return
    mmc_is_ro && MMC_BACK_RO=1
    mount -o remount,rw /mnt/mmc_ovip 2>/dev/null; MMC_RW=1
}
backup() {   # emergency copy of the file as first seen, whole or none; non-zero = could not save it
    b="$BKP/$(basename "$1")"
    [ -f "$b" ] && return 0
    root_rw; mkdir -p "$BKP" && cp -p "$1" "$b.part" && cmp -s "$1" "$b.part" && sync && mv -f "$b.part" "$b" && return 0
    rm -f "$b.part"; fail "cannot save a copy of $1 - left unchanged"; return 1
}

# ---- binary helpers ----------------------------------------------------------------
win_md5() { dd if="$1" bs=1 skip="$2" count=32 2>/dev/null | md5sum | cut -d' ' -f1; }
fsize()   { wc -c < "$1" 2>/dev/null | tr -d ' '; }
bin_state() {   # FILE SIZE WIN ORIG NEW [ALT] -> original | patched | patched-otherwise (ours too: ALT) | other | missing
    [ -f "$1" ] || { echo missing; return; }
    [ "$(fsize "$1")" = "$2" ] || { echo other; return; }
    w=$(win_md5 "$1" "$3")
    if [ "$w" = "$4" ]; then echo original
    elif [ "$w" = "$5" ]; then echo patched
    elif [ -n "$6" ] && [ "$w" = "$6" ]; then echo patched-otherwise
    else echo other; fi
}
bin_write() {   # FILE SITES new|old WIN EXPECTED-MD5: copy, write our bytes, check, swap in
    t="$1.nacu03-tmp"
    cp -p "$1" "$t" || { rm -f "$t"; say "   cannot make a temporary copy next to $1 (read-only or full?)"; return 1; }
    for s in $2; do
        o=${s%%:*}; rest=${s#*:}
        if [ "$3" = new ]; then b=${rest%%:*}; else b=${rest#*:}; fi
        # The NAC's BusyBox 1.21.1 dd knows only if/of/bs/count/skip/seek - no
        # conv=notrunc, and of= with seek= cuts the file there. So no of=: dd
        # writes to its stdout, which is the copy opened read-write (1<>, never
        # truncated), after seeking to the offset.
        printf "$b" | dd bs=1 seek="$o" 1<>"$t" 2>/dev/null
    done
    if [ "$(win_md5 "$t" "$4")" = "$5" ] && [ "$(fsize "$t")" = "$(fsize "$1")" ]; then
        # byte for byte an emergency copy (made with cp -p) again: also its time, as stock (as 05 does). The copy
        # of this feature, or of another one that patches the same library: theirs may be the stock one
        if [ "$3" = old ]; then
            for nb in "$BKP/${1##*/}" "${BKP%/*}"/*/"${1##*/}"; do
                cmp -s "$nb" "$t" && { touch -r "$nb" "$t" 2>/dev/null; break; }
            done
        fi
        sync; mv -f "$t" "$1" && return 0
        rm -f "$t"; say "   cannot swap the patched copy in for $1"; return 1
    fi
    rm -f "$t"; say "   the new bytes did not land in the temporary copy of $1"; return 1
}
bin_apply() {   # WANT FILE SIZE WIN ORIG NEW SITES [WHAT [ALT]]
    st=$(bin_state "$2" "$3" "$4" "$5" "$6" "$9")
    if [ "$1" = 1 ]; then
        case "$st" in
            patched) ;;
            original|patched-otherwise)
                free=$(df -k "$(dirname "$2")" 2>/dev/null | tail -n 1 | awk '{print $(NF-2)}')
                if ! [ "${free:-0}" -gt 4096 ] 2>/dev/null; then fail "less than 4 MB free - $2 not patched"; return 1; fi
                [ "$st" != original ] || backup "$2" || return 1
                root_rw
                if bin_write "$2" "$7" new "$4" "$6"; then say "patched $2${8:+ ($8)} (reboot to apply)"
                else fail "patching $2${8:+ ($8)} failed - file unchanged"; return 1; fi ;;
            missing) fail "$2 not found"; return 1 ;;
            *) fail "$2${8:+ ($8)}: the code at our place is not a known original (firmware 44.07.33.32, 44.07.05.22, 44.06.44.22 or 44.02.16.52; other firmware, or another change there) - not patched"; return 1 ;;
        esac
    elif [ "$st" = patched ] || [ "$st" = patched-otherwise ]; then
        root_rw
        if bin_write "$2" "$7" old "$4" "$5"; then say "restored the original code in $2${8:+ ($8)} (reboot to apply)"
        else fail "restoring $2${8:+ ($8)} failed - left patched"; return 1; fi
    fi
}

# ---- CarPlay: 4 places in 2 libraries, all of them or none ----------------------------
cp_parts() {   # the state of every place: 3 in libCarPlayAL, 1 in libCarPlayHMILib
    echo "$(bin_state "$CPAL" $CPAL_SIZE $CPAL_W1 $CPAL_O1 $CPAL_N1 $CPAL_ALT) $(bin_state "$CPAL" $CPAL_SIZE $CPAL_W2 $CPAL_O2 $CPAL_N2)" \
         "$(bin_state "$CPAL" $CPAL_SIZE $CPAL_W3 $CPAL_O3 $CPAL_N3) $(bin_state "$CPHL" $CPHL_SIZE $CPHL_WIN $CPHL_ORIG $CPHL_NEW $CPHL_ALT)"
}
cp_state() {   # patched | resized (all four, with the other CARPLAY_LOW_RES or CARPLAY_WIDTH) | original | mixed (only some places patched) | other | missing
    case " $(cp_parts) " in
        *" missing "*) echo missing ;;
        *" other "*) echo other ;;
        " patched patched patched patched ") echo patched ;;
        " patched"*" patched patched patched"*) echo resized ;;      # (only the first and the last can be "patched-otherwise")
        " original original original original ") echo original ;;
        *) echo mixed ;;
    esac
}
cp_undo() {   # the original code back at every one of our places that is patched
    bin_apply 0 "$CPAL" $CPAL_SIZE $CPAL_W1 $CPAL_O1 $CPAL_N1 "$CPAL_S1" "size told to the iPhone" $CPAL_ALT
    bin_apply 0 "$CPAL" $CPAL_SIZE $CPAL_W2 $CPAL_O2 $CPAL_N2 "$CPAL_S2" "screen type 5 in mm"
    bin_apply 0 "$CPAL" $CPAL_SIZE $CPAL_W3 $CPAL_O3 $CPAL_N3 "$CPAL_S3" "screen type 4 in mm"
    bin_apply 0 "$CPHL" $CPHL_SIZE $CPHL_WIN $CPHL_ORIG $CPHL_NEW "$CPHL_SITES" "picture place and width" $CPHL_ALT
}
cp_apply_all() {   # WANT: 1 = all 4 places patched, else none; non-zero = CarPlay left stock
    [ "$1" = 1 ] || { cp_undo; return 0; }
    case "$(cp_state)" in
        patched) return 0 ;;
        resized)   # CARPLAY_LOW_RES or CARPLAY_WIDTH was changed: one place each; when it cannot be written, all four still belong together
            bin_apply 1 "$CPAL" $CPAL_SIZE $CPAL_W1 $CPAL_O1 $CPAL_N1 "$CPAL_S1" "size told to the iPhone: $CP_FRAME" $CPAL_ALT ||
                say "   the iPhone goes on drawing $CP_ALTFRAME"
            bin_apply 1 "$CPHL" $CPHL_SIZE $CPHL_WIN $CPHL_ORIG $CPHL_NEW "$CPHL_SITES" "picture at x = 0, $CARPLAY_WIDTH px" $CPHL_ALT ||
                say "   the CarPlay picture stays $CP_ALTWIDTH px wide"
            return 0 ;;
        other|missing)
            fail "CarPlay libraries ($(cp_parts)): not a known original at our places (firmware 44.07.33.32, 44.07.05.22, 44.06.44.22 or 44.02.16.52; other firmware, or another change there) - CarPlay stays stock"
            cp_undo; return 1 ;;
    esac
    # original, or mixed (an earlier run stopped half-way): patch what is still original
    ca_f0=$FAILS
    bin_apply 1 "$CPAL" $CPAL_SIZE $CPAL_W1 $CPAL_O1 $CPAL_N1 "$CPAL_S1" "size told to the iPhone: $CP_FRAME" $CPAL_ALT &&
    bin_apply 1 "$CPAL" $CPAL_SIZE $CPAL_W2 $CPAL_O2 $CPAL_N2 "$CPAL_S2" "screen type 5: 292 mm" &&
    bin_apply 1 "$CPAL" $CPAL_SIZE $CPAL_W3 $CPAL_O3 $CPAL_N3 "$CPAL_S3" "screen type 4: 245 mm" &&
    bin_apply 1 "$CPHL" $CPHL_SIZE $CPHL_WIN $CPHL_ORIG $CPHL_NEW "$CPHL_SITES" "picture at x = 0, $CARPLAY_WIDTH px" $CPHL_ALT
    [ "$(cp_state)" = patched ] && return 0
    [ "$FAILS" = "$ca_f0" ] && fail "CarPlay: not all 4 places got patched"
    say "   CarPlay stays stock: what got patched in this run is undone (all 4 places or none)"
    cp_undo; return 1
}

# ---- CarPlay's video decoder without BWB: our library in the CarPlay service ------------
bwb_part() { [ "$(cat "$BWBPART" 2>/dev/null)" = "$BWBLIB" ]; }      # our part of the list is there
bwb_listed() { grep -qF "$BWBLIB" "$BWBLIST" 2>/dev/null; }          # our library is in the list the service starts with
bwb_why() {   # why our library cannot go into the CarPlay service; nothing = it can
    if [ ! -f "$R/etc/systemd/system/$CPUNIT" ] && [ ! -f "$R/lib/systemd/system/$CPUNIT" ]; then echo "this NAC has no $CPUNIT"
    elif [ "$(bin_state "$VPU" $VPU_SIZE $VPU_WIN $VPU_ORIG -)" != original ]; then
        echo "$VPU is not the one our library knows (firmware 44.07.33.32, 44.07.05.22, 44.06.44.22 or 44.02.16.52)"
    elif [ ! -s "$D/$BWBNAME" ]; then echo "$D/$BWBNAME is missing (run install.sh of this feature again)"
    elif [ ! -f "$SYNC" ]; then echo "the framework's $SYNC is missing (run install.sh of this feature again)"; fi
}
bwb_apply() {   # WANT: 1 = our library in the list of the CarPlay service, else not
    if [ "$1" = 1 ]; then
        if ! bwb_part; then
            root_rw       # (written in place: preload-sync.sh takes every file in that folder for the name of a service)
            if mkdir -p "$D/preload" && echo "$BWBLIB" > "$BWBPART" && bwb_part; then say "our part of the shared LD_PRELOAD list of the CarPlay service: $BWBPART"
            else rm -f "$BWBPART"; rmdir "$D/preload" 2>/dev/null; fail "cannot write $BWBPART - CarPlay's video decoder stays as from the factory"; fi
        fi
    elif [ -e "$BWBPART" ]; then
        root_rw; rm -f "$BWBPART"; rmdir "$D/preload" 2>/dev/null
        if [ -e "$BWBPART" ]; then fail "cannot remove $BWBPART"; else say "our part of the shared LD_PRELOAD list of the CarPlay service removed"; fi
    fi
    ba_want=no; bwb_part && ba_want=yes
    ba_is=no; bwb_listed && ba_is=yes
    [ "$ba_want" != "$ba_is" ] || return 0
    # the list is one for all features and written by the framework. Its exit code is not asked: another feature's
    # part may have a trouble of its own - what counts is our library
    [ -f "$SYNC" ] && sh "$SYNC"
    ba_is=no; bwb_listed && ba_is=yes
    if [ "$ba_want" = "$ba_is" ]; then say "CarPlay's video decoder: $([ "$ba_is" = yes ] && echo "without BWB" || echo "as from the factory") (reboot to apply)"
    elif [ "$ba_want" = yes ]; then fail "our library did not get into $BWBLIST - CarPlay's video decoder stays as from the factory"
    else fail "our library is still in $BWBLIST$([ -f "$SYNC" ] || echo " (the framework's $SYNC is missing - run install.sh of this feature again)")"; fi
}
bwb_state() {   # for --status
    bs_run=no; grep -lF "/$BWBNAME" "$R"/proc/[0-9]*/maps 2>/dev/null | grep -q . && bs_run=yes
    if bwb_listed; then
        if [ "$bs_run" = yes ]; then bs_t="without BWB (our library works in the CarPlay service)"
        else bs_t="without BWB from the next start of the CarPlay service (a reboot)"; fi
        [ "$CARPLAY_BWB_OFF" = 1 ] || bs_t="$bs_t, not CARPLAY_BWB_OFF=0 (run feature-apply.sh)"
    else
        bs_t="as from the factory"; [ "$bs_run" = no ] || bs_t="$bs_t from the next start of the CarPlay service (a reboot)"
        [ "$CARPLAY_BWB_OFF" = 0 ] || bs_t="$bs_t, not CARPLAY_BWB_OFF=1 ($(bs_w=$(bwb_why); echo "${bs_w:-run feature-apply.sh}"))"
    fi
    echo "$bs_t"
}

# ---- text files: panels, leftovers, our cfg and unit ----------------------------------
cfg_ours() { grep -q '^nacu=' "$CFG" 2>/dev/null; }     # /home/root/cfg is there and from NAC UNCHAINED
txt_put() {   # FILE root|mmc COMMAND [ARG...]: what COMMAND prints becomes the text of FILE; non-zero = FILE is as it was.
    # Into a copy next to FILE (its owner and mode), compared there with a second run of COMMAND, then swapped in.
    # (Up to 3.13 "cat new > FILE", unchecked: a full /tmp emptied a panel, a read-only partition went unnoticed.)
    tp=$1; tn="$1.nacu03-tmp"
    if [ "$2" = mmc ]; then mmc_rw; else root_rw; fi
    shift 2
    if { [ ! -f "$tp" ] || cp -p "$tp" "$tn"; } && "$@" > "$tn" && [ -s "$tn" ] &&
        "$@" | cmp -s - "$tn" && sync && mv -f "$tn" "$tp"; then return 0; fi
    rm -f "$tn"; say "   cannot write the whole of $tp (read-only or full?)"; return 1
}
leftover() {   # FILE root|mmc WHAT COMMAND [ARG...]: FILE without the lines an older version left, as COMMAND prints it
    lf=$1; lm=$2; lw=$3; shift 3
    "$@" | cmp -s - "$lf" && return 0      # not exactly those lines: nothing to take out
    if txt_put "$lf" "$lm" "$@"; then say "$lw"; else fail "$lf: what an older version left there stays"; fi
}
blk_has() { grep -qF "$B_MARK" "$1" 2>/dev/null; }
blk_whole() {  # FILE: every begin mark of ours is followed by our end mark (else nobody knows where our lines end)
    awk -v b="$B_MARK" -v e="$E_MARK" 'index($0, b) { if (p) bad = 1; p = 1 } index($0, e) { p = 0 } END { exit (p || bad) }' "$1"
}
blk_out() {    # FILE: its text without our block (the lines from our begin mark to our end mark)
    awk -v b="$B_MARK" -v e="$E_MARK" 'index($0, b) { skip = 1 } !skip { print } skip && index($0, e) { skip = 0 }' "$1"
}
blk_in() {     # FILE: our block as it is in the file now
    awk -v b="$B_MARK" -v e="$E_MARK" 'index($0, b) { p = 1 } p { print } p && index($0, e) { p = 0 }' "$1"
}
blk_root() {   # FILE: the id of the panel's root element (nothing = not found)
    sed -n 's/^[[:space:]]*id:[[:space:]]*\(id[LR]WHDScreenUILogicZ5\)[[:space:]]*$/\1/p' "$1" | head -n 1
}
blk_ours() {   # FILE: our current block for this panel
    sed "s/@ROOT@/$(blk_root "$1")/g" "$D/sidebar-block.qml"
}
blk_new() {    # FILE: its text with our current block right after the root id line (an older one of ours taken out)
    blk_out "$1" | awk -v bf="$D/sidebar-block.qml" -v re="$SB_ANCHOR" -v id="$(blk_root "$1")" \
        '{ print } !done && $0 ~ re { while ((getline l < bf) > 0) { gsub(/@ROOT@/, id, l); print l }; close(bf); done = 1 }'
}
blk_is_current() {   # FILE: our block is there and is the current version
    blk_has "$1" && [ "$(blk_in "$1" | md5sum)" = "$(blk_ours "$1" | md5sum)" ]
}

whd_full() { awk '/^\[/ {s = $0; sub(/\r$/, "", s)} s == "[WHD]" && /^FULLSCREEN=/ {l = $0; sub(/\r$/, "", l); print l; exit}' "$1" 2>/dev/null; }

# ---- --status ------------------------------------------------------------------------
if [ "$1" = "--status" ]; then
    echo "$ID status (version 3.18):"
    echo "  switches: AA_CFG=$AA_CFG PATCH_AAP=$PATCH_AAP PATCH_HMI=$PATCH_HMI SIDEBARS=$SIDEBARS CARPLAY_FULLSCREEN=$CARPLAY_FULLSCREEN (DISABLED: $DIS)"
    echo "  AA_LOW_RES=$AA_LOW_RES CARPLAY_LOW_RES=$CARPLAY_LOW_RES CARPLAY_WIDTH=$CARPLAY_WIDTH CARPLAY_BWB_OFF=$CARPLAY_BWB_OFF${BADWORDS:+ ($BADWORDS)}"
    if [ ! -f "$CFG" ]; then c=none; elif grep -q '^nacu=' "$CFG"; then c="ours"; else c="foreign (not from NAC UNCHAINED)"; fi
    echo "  /home/root/cfg: $c"
    echo "  the frame of Android Auto: $(if cfg_ours; then sed -n 's/^videoResolution=//p' "$CFG" | head -n 1; else echo stock; fi); the place of a 720p picture in libAAutoHMILib: $(bin_state "$HMIL" $HMIL_SIZE $HMIL_YWIN $HMIL_YORIG $HMIL_YNEW)"
    echo "  conn_AndroidAutoProjection.out: $(bin_state "$AAP" $AAP_SIZE $AAP_WIN $AAP_ORIG $AAP_NEW)"
    echo "  libAAutoHMILib.so.1.0.0: $(bin_state "$HMIL" $HMIL_SIZE $HMIL_WIN $HMIL_ORIG $HMIL_NEW)"
    n=0; k=0
    for f in $SB_FILES; do
        blk_has "$SB/$f" && n=$((n + 1))
        blk_is_current "$SB/$f" && k=$((k + 1))
    done
    echo "  side panels with our block: $n of 4 (current version: $k)"
    c=$(cp_state); echo "  CarPlay libraries, 4 places: $c ($(cp_parts))"
    case "$c" in
    original) a=stock; b=stock ;;
    patched|resized)
        a=$CP_FRAME; b="$CARPLAY_WIDTH px"
        [ "$(bin_state "$CPAL" $CPAL_SIZE $CPAL_W1 $CPAL_O1 $CPAL_N1)" = patched ] || a="$CP_ALTFRAME, not CARPLAY_LOW_RES=$CARPLAY_LOW_RES (run feature-apply.sh)"
        [ "$(bin_state "$CPHL" $CPHL_SIZE $CPHL_WIN $CPHL_ORIG $CPHL_NEW)" = patched ] || b="$CP_ALTWIDTH px, not CARPLAY_WIDTH=$CARPLAY_WIDTH (run feature-apply.sh)" ;;
    *) a="not clear, the 4 places are $c"; b=$a ;;
    esac
    echo "  the frame the iPhone draws: $a"
    echo "  the CarPlay picture: $b"
    echo "  CarPlay's video decoder: $(bwb_state)"
    [ -f "$BWBLOG" ] && echo "  its log ($BWBLOG), last line: $(tail -n 1 "$BWBLOG")"
    echo "  the watcher follows CarPlay (carplay-on): $([ -f "$CPMARK" ] && echo yes || echo no)"
    a=$(systemctl is-active "$UNIT" 2>/dev/null)
    echo "  watcher: ${a:-unknown}, $FLAG = $(cat "$FLAG" 2>/dev/null || echo none)"
    [ -f "$WLOG" ] && echo "  watcher log, last line: $(tail -n 1 "$WLOG")"
    l=""; [ "$(whd_full "$AREAS")" = "FULLSCREEN=@Rect(0 0 1920 720)" ] && l="$l ScreenAreas.ini"
    for f in $V2_QML; do grep -qF "$V2_L1" "$f" 2>/dev/null && l="$l ${f##*/}"; done
    for f in $SB_FILES; do grep -qF "$V3D_L1" "$SB/$f" 2>/dev/null && l="$l $f(early-v3)"; done
    echo "  older version leftovers:${l:- none}"
    exit 0
fi

[ -z "$BADWORDS" ] || [ "$DIS" = yes ] || fail "$D/config: $BADWORDS"      # (being undone: a wrong word is no hindrance)

# ---- 0. leftovers of version 2 and of the first version 3 (line by line) ---------------
areas_stock() {
    awk '/^\[/ {s = $0; sub(/\r$/, "", s)}
         { l = $0; cr = ""; if (sub(/\r$/, "", l)) cr = "\r" }
         s == "[WHD]" && l == "FULLSCREEN=@Rect(0 0 1920 720)" { print "FULLSCREEN=@Rect(320 0 1280 720)" cr; next }
         { print }' "$AREAS"
}
v2_out() {
    awk -v a="$V2_L1" '{ L[NR] = $0 }
        END { i = 1; while (i <= NR) { if (L[i] == a && L[i+1] == "    x: 0" && L[i+2] == "    width: ScreenInfo.width") { i += 3; continue }; print L[i]; i++ } }' "$1"
}
v3d_out() {
    awk -v a="$V3D_L1" '{ L[NR] = $0 }
        END { i = 1; while (i <= NR) { if (L[i] == a && L[i+6] == "    Timer {" && L[i+19] == "    }") { i += 20; continue }; print L[i]; i++ } }' "$1"
}
if [ "$(whd_full "$AREAS")" = "FULLSCREEN=@Rect(0 0 1920 720)" ]; then
    leftover "$AREAS" root "version 2 leftover: [WHD] FULLSCREEN back to 320 0 1280 720 in $AREAS" areas_stock
fi
for f in $V2_QML; do
    grep -qF "$V2_L1" "$f" 2>/dev/null || continue
    leftover "$f" mmc "version 2 leftover: removed our 3 lines from $f" v2_out "$f"
done
for n in $SB_FILES; do
    f="$SB/$n"
    grep -qF "$V3D_L1" "$f" 2>/dev/null || continue
    leftover "$f" mmc "early version 3 leftover: removed the old block from $f" v3d_out "$f"
done

# ---- 1. Android Auto: the two programs (first: the rest depends on them) ----------------
bin_apply "$PATCH_AAP" "$AAP" $AAP_SIZE $AAP_WIN $AAP_ORIG $AAP_NEW "$AAP_SITES"

# The whole screen or all stock, nothing between - the service, x = 0 and cfg only together:
# - without the patched service the 1080p picture is cut to an 800x120 strip, and x = 0 is wrong
#   for the stock picture, 1280 px wide (it would start under the left side panel). So this check
#   comes before the library. Versions up to 3.12 left the library patched alone (with PATCH_AAP=0;
#   3.12 also on firmware 44.02.16.52, where it knows the library but not the service) - it is put
#   back here;
# - without x = 0 the 1920 px picture would start at 320, its right end off the screen (up to 3.13
#   PATCH_HMI=0 did that);
# - without cfg the phone sends the stock picture, and x = 0 is wrong for it again.
if [ "$AA_CFG" = 1 ] && [ "$(bin_state "$AAP" $AAP_SIZE $AAP_WIN $AAP_ORIG $AAP_NEW)" != patched ]; then
    fail "conn_AndroidAutoProjection.out is not patched - x = 0 (libAAutoHMILib) and $CFG left out, Android Auto stays stock"
    AA_CFG=0; PATCH_HMI=0; SIDEBARS=0
fi
bin_apply "$PATCH_HMI" "$HMIL" $HMIL_SIZE $HMIL_WIN $HMIL_ORIG $HMIL_NEW "$HMIL_SITES"
if [ "$AA_CFG" = 1 ] && [ "$(bin_state "$HMIL" $HMIL_SIZE $HMIL_WIN $HMIL_ORIG $HMIL_NEW)" != patched ]; then
    fail "libAAutoHMILib is not patched - $CFG left out, Android Auto stays stock"
    AA_CFG=0; SIDEBARS=0
fi

# ---- 2. /home/root/cfg (this feature's own file; only key=value lines) ----------------
cfg_text() {   # the key=value lines of ./cfg or ./cfg720, always with our line nacu= (it tells our file from a foreign one: the undo looks for it)
    awk '{ gsub(/\r/, "") } /=/ { print } /^nacu=/ { n = 1 } END { if (!n) print "nacu=fullscreen" }' "$AA_SRC"
}
cfg_put() {    # non-zero = no cfg of ours is there; whatever could not be done is said
    cfg_text | cmp -s - "$CFG" 2>/dev/null && grep -q '^readFromFile=true$' "$CFG" && return 0
    cfg_text | grep -q '^readFromFile=true$' || { fail "$AA_SRC has no line readFromFile=true - the NAC would not read $CFG"; return 1; }
    root_rw
    if [ -f "$CFG" ] && ! grep -q '^nacu=' "$CFG"; then
        if mkdir -p "$BKP" && cp "$CFG" "$BKP/cfg.found-before" && cmp -s "$CFG" "$BKP/cfg.found-before"; then
            say "a foreign $CFG existed - saved to $BKP/cfg.found-before"
        else fail "a foreign $CFG is there and could not be saved to $BKP/cfg.found-before - left as it is"; return 1; fi
    fi
    mkdir -p "$(dirname "$CFG")"
    if txt_put "$CFG" root cfg_text && chmod 644 "$CFG"; then say "installed $CFG"; return 0; fi
    fail "could not write $CFG"
    grep -q '^nacu=' "$CFG" 2>/dev/null || return 1
    say "   the one 03 wrote there before stays in use"
}
# a 720p frame (AA_LOW_RES=1, or a ./cfg someone changed to it) needs the second place in libAAutoHMILib: changed
# before such a cfg is written, given back after it is gone - the stock instruction never meets a 720p picture, which
# would stand 60 rows too low. A 1080p picture stands right with either.
if [ "$AA_CFG" = 1 ] && cfg_text | grep -q '^videoResolution=720p$' &&
    ! bin_apply 1 "$HMIL" $HMIL_SIZE $HMIL_YWIN $HMIL_YORIG $HMIL_YNEW "$HMIL_YSITES" "the place of a 720p picture" && [ "$AA_LOW_RES" = 1 ]; then
    say "   without it a 720p picture would stand 60 rows too low: $D/cfg is used instead, as with AA_LOW_RES=0"
    AA_SRC=$D/cfg
fi
if [ "$AA_CFG" = 1 ] && ! cfg_put; then
    say "   without it x = 0 (libAAutoHMILib) is wrong too: Android Auto stays stock"
    bin_apply 0 "$HMIL" $HMIL_SIZE $HMIL_WIN $HMIL_ORIG $HMIL_NEW "$HMIL_SITES"
    AA_CFG=0; SIDEBARS=0
fi
if [ "$AA_CFG" != 1 ] && [ -f "$CFG" ] && grep -q '^nacu=' "$CFG"; then
    root_rw
    if rm -f "$CFG"; then say "removed $CFG"; else fail "could not remove $CFG"; fi
fi
if ! cfg_ours || ! grep -q '^videoResolution=720p$' "$CFG"; then
    bin_apply 0 "$HMIL" $HMIL_SIZE $HMIL_YWIN $HMIL_YORIG $HMIL_YNEW "$HMIL_YSITES" "the place of a 720p picture"
fi

# ---- 3. side panels: our marked block in each QML file -------------------------------
CAN_HIDE=1                     # 0 = a side panel, or the watcher, will not do its part (see 5)
for n in $SB_FILES; do
    f="$SB/$n"
    [ -f "$f" ] || continue    # at boot /mnt/mmc_ovip may not be mounted yet
    if [ "$SIDEBARS" = 1 ]; then blk_is_current "$f" && continue
    else blk_has "$f" || continue; fi
    if blk_has "$f" && ! blk_whole "$f"; then
        fail "our block in $f has lost its end mark - the file is left as it is (as 03 first saw it: $BKP/$n)"
        CAN_HIDE=0; continue
    fi
    if [ "$SIDEBARS" != 1 ]; then
        if txt_put "$f" mmc blk_out "$f"; then say "removed our block from $f"
            if cmp -s "$BKP/$n" "$f"; then touch -r "$BKP/$n" "$f" 2>/dev/null; fi    # the stock file again: its time too
        else fail "could not remove our block from $f"; fi
        continue
    fi
    [ -n "$(blk_root "$f")" ] || { fail "root id not found in $f - unchanged"; CAN_HIDE=0; continue; }
    old=no; if blk_has "$f"; then old=yes; else backup "$f" || { CAN_HIDE=0; continue; }; fi
    if blk_new "$f" | grep -qF "$E_MARK" && txt_put "$f" mmc blk_new "$f"; then
        [ "$old" = yes ] && say "replacing our older block in $f"
        say "added our block to $f"
    else fail "could not add our block to $f - unchanged"; CAN_HIDE=0; fi
done

# ---- 4. watcher service (this feature's own unit) --------------------------------------
if [ "$SIDEBARS" = 1 ]; then
    if ! cmp -s "$D/$UNIT" "$UNIT_DST" 2>/dev/null; then
        # a changed unit (an upgrade): the running watcher is the old one - the new one is started below
        if txt_put "$UNIT_DST" root cat "$D/$UNIT" && chmod 644 "$UNIT_DST"; then RELOAD=1; RESTART_W=1; say "installed $UNIT_DST"
        else fail "could not write $UNIT_DST - the side panels may not hide"; CAN_HIDE=0; fi
    fi
    if [ ! -L "$UNIT_WANTS" ] && [ ! -e "$UNIT_WANTS" ]; then
        root_rw; mkdir -p "$(dirname "$UNIT_WANTS")"
        if ln -s "../$UNIT" "$UNIT_WANTS"; then RELOAD=1
        else fail "could not link $UNIT_WANTS - the watcher would not start"; CAN_HIDE=0; fi
    fi
    if [ -L "$UNIT_WANTS_OLD" ] || [ -e "$UNIT_WANTS_OLD" ]; then
        root_rw; rm -f "$UNIT_WANTS_OLD"; RELOAD=1; say "the watcher now starts with basic.target (version 3.9)"
    fi
else
    if [ -e "$UNIT_DST" ] || [ -L "$UNIT_WANTS" ] || [ -e "$UNIT_WANTS" ] || [ -L "$UNIT_WANTS_OLD" ] || [ -e "$UNIT_WANTS_OLD" ]; then
        systemctl stop "$UNIT" 2>/dev/null
        root_rw; RELOAD=1
        if rm -f "$UNIT_WANTS" "$UNIT_WANTS_OLD" "$UNIT_DST"; then say "removed $UNIT"; else fail "could not remove $UNIT"; fi
    fi
    [ -f "$FLAG" ] && echo 0 > "$FLAG"
    rm -f "$MARK"
fi

# ---- 5. CarPlay across the whole screen (only with side panels that can hide) ----------
CP_WANT=0
if [ "$CARPLAY_FULLSCREEN" = 1 ]; then
    if [ "$SIDEBARS" != 1 ]; then say "CARPLAY_FULLSCREEN needs the side panels that hide (SIDEBARS, off too while AA_CFG is 0 or Android Auto is not patched) - CarPlay stays stock"
    elif [ "$CAN_HIDE" != 1 ]; then say "a side panel would not hide (the line with !! above) - CarPlay stays stock"
    else CP_WANT=1; fi
fi
cp_apply_all "$CP_WANT"
case "$CP_WANT $(cp_state)" in "1 patched"|"1 resized") CP_ON=1 ;; *) CP_ON=0 ;; esac
if [ "$CP_ON" = 1 ]; then
    if [ ! -f "$CPMARK" ]; then
        root_rw; echo "the CarPlay part of 03 is applied: the watcher follows CarPlay too" > "$CPMARK"
        if [ -f "$CPMARK" ]; then RESTART_W=1; say "the watcher follows CarPlay too"
        else fail "could not write $CPMARK - the panels would not hide for CarPlay, so it stays stock"; cp_undo; fi
    fi
elif [ -e "$CPMARK" ]; then
    root_rw
    if rm -f "$CPMARK"; then RESTART_W=1; say "the watcher no longer follows CarPlay"; else fail "could not remove $CPMARK"; fi
fi

# ---- 6. CarPlay's video decoder without BWB (does not depend on the parts above) --------
if [ "$CARPLAY_BWB_OFF" = 1 ]; then
    w=$(bwb_why)
    [ -z "$w" ] || { fail "CARPLAY_BWB_OFF=1: $w - CarPlay's video decoder stays as from the factory"; CARPLAY_BWB_OFF=0; }
fi
bwb_apply "$CARPLAY_BWB_OFF"

[ "$RELOAD" = 1 ] && systemctl daemon-reload 2>/dev/null
if [ "$SIDEBARS" = 1 ]; then
    # the watcher reads carplay-on only when it starts: restart it when that changed
    if [ "$RESTART_W" = 1 ]; then systemctl --no-block restart "$UNIT" 2>/dev/null
    elif [ "$RELOAD" = 1 ]; then systemctl --no-block start "$UNIT" 2>/dev/null; fi
fi

sync
[ "$MMC_BACK_RO" = 1 ] && mount -o remount,ro /mnt/mmc_ovip 2>/dev/null
# exit 2 = something asked for in ./config was not applied (see the !! lines);
# install.sh / uninstall.sh report it, boot-apply.sh only logs it
[ "$FAILS" = 0 ] && exit 0
say "$FAILS part(s) not applied - see the lines with !!"
exit 2
