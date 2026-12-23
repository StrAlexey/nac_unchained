#!/bin/sh
# ============================================================================
# NAC UNCHAINED - 08 Rear Camera Tweaks - feature-apply.sh (version 2.1, 18.12.2026:
# the firmware in its message; version 2, 13.12.2026)
# Idempotent. Run by install.sh / uninstall.sh and at every boot by
# nac-unchained.service.
#     sh feature-apply.sh            our hooks in /etc as they should be
#     sh feature-apply.sh --status   only report, change nothing
#  - normal:
#      preload/ovip-parking-aid.service (in this folder): our part of the shared
#        LD_PRELOAD list of parkaid - it loads libnacu08cam.so from this folder (no
#        order: any place in the list will do). The framework's preload-sync.sh
#        writes the one drop-in (ovip-parking-aid.service.d/zz-nacu-preload.conf).
#        Without the switch of the boot the library changes nothing at all.
#      /etc/systemd/system/nacu08-camera.service, nacu08-guard.service, identical
#        to the copies in this folder, each enabled with a link in
#        oip-cpi-mandatory.target.wants (the stock folder that starts parkaid; it is
#        never made or removed by us):
#          nacu08-camera.service  the switch and, with full=1, our QML of the camera
#                                 screen for the boot (camera-boot.sh boot), before
#                                 parkaid and DriveApplication start;
#          nacu08-guard.service   the boot guard and the failure watch (camera-boot.sh
#                                 guard);
#      only while parkaid is the one install.sh found (the MD5 of its five files,
#      stock.md5: the list of firmware 44.07.33.32 or 44.06.44.22) - otherwise nothing
#      of 08 is there, and parkaid is stock (after a firmware update: install.sh again).
#  - DISABLED (a file of that name in this folder) or switched off by the guard
#    (state/tripped): the two units, their links and our part away (the guard stops
#    at once; our library leaves parkaid with the next reboot). What the boot did
#    (the switch, our QML) stays until the reboot: the camera keeps one look until
#    then.
# Independence: no stock or other feature's file is changed; only files with our
# own names are added and removed; the shared drop-in is written only by the
# framework.
# Exit code: 0 when everything asked for is done, 1 otherwise (lines with !!).
# NACU_ROOT / NACU_TMP are only for tests on a PC (empty on the NAC).
# ============================================================================
R=${NACU_ROOT:-}
TMPD=${NACU_TMP:-/tmp}
ID=08-rear-camera
D=$R/opt/nac-unchained/features/$ID
ST=$D/state
SYSD=$R/etc/systemd/system
WANTS=$SYSD/oip-cpi-mandatory.target.wants
UNITS="nacu08-camera.service nacu08-guard.service"
CAM=ovip-parking-aid.service
SHARED=$SYSD/$CAM.d/zz-nacu-preload.conf
PART=$D/preload/$CAM
LIB=/opt/nac-unchained/features/$ID/libnacu08cam.so      # as parkaid sees it
SYNC=$R/opt/nac-unchained/preload-sync.sh
PK_OK=$D/parkaid-verified                  # "ls -l" of parkaid's five files when their MD5 was right
SWITCH=$TMPD/nacu08-cam
RUN=$R/run/nacu08
QPATH=/mnt/mmc_ovip/media/datastore/ui/HMIApplications/Vehicle/DriveHMILib/qml/DriveHMILib/DRIVE_0158SkinLogic.qml
PROBE=$R/run/systemd/system/$CAM.d/zzz-nacu08-cam.conf     # there while the bench probe of 08 runs
NAMES="on trace shader amount flat rcas hires full fullw mainx panelx panels ext zoom zoomy main panel lines bench pix mirror aas dump full40 full50 pano wins"
changed=0; FAILS=0

say()  { echo "$ID: $*"; }
fail() { echo "$ID: !! $*"; FAILS=$((FAILS + 1)); }
rw()   { [ "$changed" = 1 ] || mount -o remount,rw / 2>/dev/null; changed=1; }
present() { if [ -e "$1" ] || [ -L "$1" ]; then echo present; else echo absent; fi; }
md5() { { md5sum < "$1"; } 2>/dev/null | cut -c1-32; }
put() {      # put <source> <target> <mode>: our unit, written via a new file and mv
    cmp -s "$1" "$2" 2>/dev/null && return 0
    rw
    if cp "$1" "$2.nacu08-new" 2>/dev/null && chmod "$3" "$2.nacu08-new" && mv -f "$2.nacu08-new" "$2"; then
        say "installed $2"
    else
        rm -f "$2.nacu08-new"; fail "cannot install $2"
    fi
}
words() {      # the WORDS of the config (its last WORDS line), nothing when there is none - as camera-boot.sh
    tr -d '\r' < "$D/config" 2>/dev/null | sed -n 's/^WORDS="\([^"]*\)"[[:space:]]*$/\1/p' | tail -n 1
}
words_bad() {  # WORDS -> what makes them unusable (nothing when they are usable) - as camera-boot.sh
    case "$1" in
        '') echo "no WORDS in the config"; return 0 ;;
        *[!a-zA-Z0-9=.\ ]*) echo "WORDS with characters other than letters, digits, \"=\", \".\" and spaces"; return 0 ;;
    esac
    [ "${#1}" -le 500 ] || echo "WORDS longer than 500 characters"
}
words_unknown() {  # WORDS -> the words whose names our library does not know (it ignores them)
    set -f
    wu=""
    for wu_w in $1; do
        case " $NAMES " in *" ${wu_w%%=*} "*) ;; *) wu="$wu$wu_w " ;; esac
    done
    set +f
    echo "$wu"
}
parkaid_known() {  # are parkaid's five files the ones our library was made for (stock.md5)?
    pk_files=$(awk -v q="$QPATH" 'NF == 2 && $2 != q { print $2 }' "$D/stock.md5" 2>/dev/null)
    [ "$(echo "$pk_files" | grep -c .)" = 5 ] || return 1
    for pk_f in $pk_files; do
        [ -f "$R$pk_f" ] || return 1
    done
    pk_sig=$(for pk_f in $pk_files; do ls -l "$R$pk_f"; done 2>/dev/null)
    # checked before and neither size nor time changed since: no MD5 at every boot
    [ -f "$PK_OK" ] && [ "$(cat "$PK_OK" 2>/dev/null)" = "$pk_sig" ] && return 0
    while read -r pk_s pk_f; do
        [ -n "$pk_f" ] || continue
        [ "$pk_f" = "$QPATH" ] && continue
        [ "$(md5 "$R$pk_f")" = "$pk_s" ] || return 1
    done < "$D/stock.md5"
    echo "$pk_sig" > "$PK_OK" 2>/dev/null
    return 0
}
part_on() {    # our part of the shared LD_PRELOAD list of parkaid (no order of its own)
    if [ ! -f "$PART" ] || [ "$(cat "$PART")" != "$LIB" ]; then
        if mkdir -p "$D/preload" && echo "$LIB" > "$PART"; then say "our part of the shared LD_PRELOAD list of parkaid: $PART"
        else fail "cannot write $PART"; fi
    fi
}
part_off() {
    if [ -e "$PART" ]; then
        rm -f "$PART"
        if [ -e "$PART" ]; then fail "cannot remove $PART"; else say "our part of the shared LD_PRELOAD list of parkaid removed"; fi
    fi
    rmdir "$D/preload" 2>/dev/null
    return 0
}
sync_list() {  # the framework writes the shared drop-in from the parts of all features
    if [ -f "$SYNC" ]; then
        sh "$SYNC" || fail "the shared LD_PRELOAD list could not be written (the lines with !! above)"
    elif [ "$OFF" != 0 ] && ! grep -qF "$LIB" "$SHARED" 2>/dev/null; then
        :   # switching off with no framework there (an uninstall when nothing is installed): no list names our library
    else
        fail "the framework's $SYNC is missing - run install.sh of this feature again"
    fi
}
units_off() {  # units_off <why>: our units stopped (the guard ends; the boot's switch and QML stay), units and links away
    for u in $UNITS; do
        if [ -e "$SYSD/$u" ] || [ -L "$WANTS/$u" ] || [ -e "$WANTS/$u" ]; then
            systemctl stop "$u" 2>/dev/null
        fi
        for f in "$WANTS/$u" "$SYSD/$u"; do
            [ -e "$f" ] || [ -L "$f" ] || continue
            rw; rm -f "$f"
            if [ -e "$f" ] || [ -L "$f" ]; then fail "cannot remove $f"; else say "$1 - removed $f"; fi
        done
    done
}

OFF=0
[ -e "$D/DISABLED" ] && OFF=1
[ "$OFF" = 0 ] && [ -e "$ST/tripped" ] && OFF=2

if [ "$1" = "--status" ]; then
    case "$OFF" in
        1) st="DISABLED (switched off)" ;;
        2) st="switched OFF by its guard: $(cat "$ST/tripped" 2>/dev/null) [run install.sh to try again]" ;;
        *) st=on ;;
    esac
    say "state: $st"
    say "  guard: unconfirmed boots in a row: $(cat "$ST/pending" 2>/dev/null || echo 0) (switches off at 3); failures of parkaid / DriveApplication on this boot: $(cat "$RUN/fails" 2>/dev/null || echo 0) (switches off at 2)"
    W=$(words)
    bad=$(words_bad "$W")
    # !! only while 08 is on: switched off, its boots are stock anyway (and an uninstall when 08
    # is not installed - no config there - shows no line with !!)
    if [ -z "$bad" ]; then n=""; elif [ "$OFF" = 0 ] && [ -d "$D" ]; then n=" - !! $bad: the boots are stock"; else n=" - $bad"; fi
    say "  config: WORDS=\"$W\" ($D/config)$n"
    wu=$(words_unknown "$W")
    [ -n "$wu" ] && say "  config: words our library does not know (it ignores them): $wu"
    for u in $UNITS; do
        say "  unit $SYSD/$u: $(present "$SYSD/$u"), enabled: $(present "$WANTS/$u")"
    done
    if [ -f "$SHARED" ] && grep -qF "$LIB" "$SHARED"; then t="in it"; else t="NOT in it"; fi
    say "  library: our part $PART: $(present "$PART"); the shared drop-in $SHARED: $(present "$SHARED"), our library $t; program files: $(present "$D/libnacu08cam.so") / $(present "$D/DRIVE_0158SkinLogic.qml")"
    if [ -z "$R" ]; then
        if [ -f "$RUN/applied" ]; then say "  running now: 08 applied on this boot ($(cat "$RUN/applied" 2>/dev/null))"
        else say "  running now: nothing of 08 applied on this boot (the last lines of $ST/boots.log say why)"; fi
        sw=$(cat "$SWITCH" 2>/dev/null)
        if [ -z "$sw" ]; then say "  running now: no switch $SWITCH - our library changes nothing"
        elif [ "$sw" = "on $W" ]; then say "  running now: switch \"$sw\" (as the config)"
        else say "  running now: switch \"$sw\" - the config differs: it takes effect with the next reboot"; fi
        if awk -v p="$QPATH" '$5 == p { f = 1 } END { exit !f }' /proc/self/mountinfo 2>/dev/null; then
            if [ "$(md5 "$QPATH")" = "$(awk '$2 == "DRIVE_0158SkinLogic.qml" { print $1; exit }' "$D/payload.md5" 2>/dev/null)" ]; then q="ours (a bind mount)"
            else q="a bind mount, NOT ours"; fi
        else
            q="the stock one"
        fi
        say "  running now: the camera screen's QML: $q"
        p=$(systemctl show --no-pager -p MainPID $CAM 2>/dev/null | sed -n 's/^MainPID=//p')
        if [ -z "$p" ] || [ "$p" = 0 ] || [ ! -d "/proc/$p" ]; then t="parkaid does not run"
        elif grep -q libnacu08cam "/proc/$p/maps" 2>/dev/null; then t="loaded in parkaid (pid $p)"
        else t="NOT loaded in parkaid (pid $p) - it gets it when parkaid starts (reboot)"; fi
        say "  running now: our library $t; the guard $(systemctl is-active nacu08-guard.service 2>&1)"
        [ -e "$PROBE" ] && say "  running now: !! the bench probe of 08 (cam-try.sh) runs - it, not the feature, sets the camera until its stop or a reboot"
        [ -f "$TMPD/nacu08-cam.log" ] && grep -E 'switch: |full: ' "$TMPD/nacu08-cam.log" | tail -n 2 | sed "s/^/$ID:   the library's last words: /"
    fi
    if [ -s "$ST/boots.log" ]; then
        say "  the last boots ($ST/boots.log):"
        tail -n 6 "$ST/boots.log" | sed "s/^/$ID:     /"
    fi
    exit 0
fi

if [ "$OFF" = 0 ]; then
    # ---- can 08 work on this NAC? (otherwise everything of it stays off, parkaid stock)
    if [ ! -d "$WANTS" ]; then
        fail "$WANTS is not on this NAC - 08 cannot start before parkaid; it stays off"; OFF=3
    elif [ ! -f "$SYSD/$CAM" ]; then
        fail "parkaid's unit $SYSD/$CAM is not on this NAC - 08 stays off"; OFF=3
    elif [ ! -f "$D/libnacu08cam.so" ] || [ ! -f "$D/camera-boot.sh" ]; then
        fail "$D/libnacu08cam.so or camera-boot.sh is missing - run install.sh again (08 stays off until then)"; OFF=3
    elif ! parkaid_known; then
        fail "parkaid is not the one 08 was installed for (the MD5 of its files, $D/stock.md5; a firmware update? run install.sh again) - 08 stays off, parkaid stock"; OFF=3
    fi
fi

if [ "$OFF" = 0 ]; then
    for u in $UNITS; do
        if [ ! -f "$D/$u" ]; then
            fail "$D/$u is missing - run install.sh again"
            continue
        fi
        put "$D/$u" "$SYSD/$u" 644
        if [ ! -L "$WANTS/$u" ] && [ ! -e "$WANTS/$u" ]; then
            rw
            if ln -s "../$u" "$WANTS/$u" 2>/dev/null; then say "enabled $u"
            else fail "cannot enable $u ($WANTS/$u)"; fi
        fi
    done
    part_on
    sync_list
    bad=$(words_bad "$(words)")
    [ -n "$bad" ] && fail "$bad ($D/config) - the boots are stock until it is put right"
else
    case "$OFF" in
        1) why=DISABLED ;;
        2) why="switched off by its guard" ;;
        *) why="cannot work here" ;;
    esac
    units_off "$why"
    part_off
    sync_list
fi

if [ "$changed" = 1 ]; then
    sync
    systemctl daemon-reload 2>/dev/null
fi
[ "$FAILS" = 0 ]
