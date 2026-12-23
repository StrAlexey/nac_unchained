#!/bin/sh
# ============================================================================
# NAC UNCHAINED - 08 Rear Camera Tweaks - camera-boot.sh (version 2, 13.12.2026)
#   sh camera-boot.sh boot    at every boot, run by nacu08-camera.service BEFORE
#                             parkaid and DriveApplication (the unit is ordered so)
#   sh camera-boot.sh guard   at every boot, run by nacu08-guard.service after it
#                             (Type=simple: nothing waits for it); it runs until
#                             the NAC goes down
# What a boot gets (nothing is written into a stock file; all of it is gone at the
# next boot):
#  - the switch /tmp/nacu08-cam "on WORDS" (WORDS of the config): our library is in
#    parkaid's shared LD_PRELOAD list (feature-apply.sh) and reads the switch when
#    parkaid starts - the views of the rear camera drawn by our programs; without
#    the switch the library changes nothing at all;
#  - with full=1 in WORDS: our QML of the camera screen laid over the stock one for
#    this boot (a bind mount from this folder) - DriveApplication shows the camera on
#    the whole screen while our library says so (its layout file
#    /tmp/nacu08-cam-layout); without that file our QML acts as the stock one.
#    Version 2: also the view from above and the 180 view on the whole screen; while
#    feature 03 keeps the side panels hidden, the QML moves the stock bottom bar and
#    back arrow into windows of its own across the whole screen (wins=0: stock).
# Everything or nothing: the words of the config, our files (payload.md5), parkaid's
# five files and, with full=1, the stock QML of the camera screen (stock.md5: the list
# of the firmware install.sh found - our QML is the one
# made for it) are checked before anything is done; after the mount the QML path is
# checked again. Any difference: nothing is done (or everything is taken off again),
# this boot is stock. Also when systemd stops this script (time limit). Also stock:
# DISABLED, switched off by the guard, parkaid (with full=1 also DriveApplication)
# already running - too late for this boot.
# Boot guard: state/pending counts the boots that applied 08 and were not confirmed
# by "guard" (parkaid - with full=1 also DriveApplication - alive at 45 s of uptime,
# no failure before). At GUARD_MAX such boots in a row 08 switches itself off
# (state/tripped) until install.sh runs again.
# Failure watch ("guard"): a new main process of parkaid or (full=1) DriveApplication
# whose recovery unit ran meanwhile is a failure (the NAC's recovery restarts parkaid
# 3 times and then the whole NAC - OnFailure=recovery@...:6; DriveApplication 3 times
# and then it loses its saved data - recovery@...:3). At FAIL_MAX failures on one boot
# 08 switches itself off at once: the switch goes (our library changes nothing within
# a second; the size of the views stays until parkaid starts again), and our QML too
# when DriveApplication failed. Not counted: a restart without the recovery (a service
# restarted by hand) and anything while the bench probe of 08 (cam-try.sh) runs.
# Logs: ${NACU_TMP:-/tmp}/nacu08-boot.log (this boot), state/boots.log (one line per
# event, the last 30 kept). NACU_ROOT / NACU_TMP / NACU08_SLEEP / NACU08_ROUNDS are
# only for tests on a PC.
# ============================================================================
R=${NACU_ROOT:-}
TMPD=${NACU_TMP:-/tmp}
ID=08-rear-camera
D=$R/opt/nac-unchained/features/$ID
ST=$D/state
RUN=$R/run/nacu08
MARK=$RUN/applied                          # this boot applied 08: what (for the guard and --status)
FAILF=$RUN/fails                           # the failures of this boot (for --status)
SWITCH=$TMPD/nacu08-cam
LOG=$TMPD/nacu08-boot.log
QPATH=/mnt/mmc_ovip/media/datastore/ui/HMIApplications/Vehicle/DriveHMILib/qml/DriveHMILib/DRIVE_0158SkinLogic.qml
QML=$R$QPATH
OURQML=$D/DRIVE_0158SkinLogic.qml
OURLIB=$D/libnacu08cam.so
CAM=ovip-parking-aid.service
APP=ovip-sys-veh-drive-app.service
CAMREC=recovery@ovip-parking-aid:6.service
APPREC=recovery@ovip-sys-veh-drive-app:3.service
PROBE=$R/run/systemd/system/$CAM.d/zzz-nacu08-cam.conf     # there while the bench probe of 08 runs
GUARD_MAX=3
FAIL_MAX=2
CONFIRM_AT=45
NAMES="on trace shader amount flat rcas hires full fullw mainx panelx panels ext zoom zoomy main panel lines bench pix mirror aas dump full40 full50 pano wins"
MODE=${1:-}

case "$MODE" in
    boot|guard) ;;
    *) echo "usage: sh camera-boot.sh boot | guard"; exit 2 ;;
esac
up() { { read -r up_s up_r < "$R/proc/uptime"; } 2>/dev/null || { echo 0; return; }; echo "${up_s%%.*}"; }
say() { echo "$(up) $MODE: $*" >> "$LOG" 2>/dev/null; echo "$ID: $*"; }
md5() { { md5sum < "$1"; } 2>/dev/null | cut -c1-32; }
listed() { awk -v n="$2" '$2 == n { print $1; exit }' "$1" 2>/dev/null; }    # listed LIST NAME -> its MD5
same() {       # same FILE LIST NAME: FILE has the MD5 that LIST gives for NAME (not in the list: no)
    sm_w=$(listed "$2" "$3")
    [ -n "$sm_w" ] && [ "$(md5 "$1")" = "$sm_w" ]
}
bound() { awk -v p="$QPATH" '$5 == p { f = 1 } END { exit !f }' "$R/proc/self/mountinfo" 2>/dev/null; }
record() {     # one line into state/boots.log, the last 30 kept
    mkdir -p "$ST" 2>/dev/null
    { tail -n 29 "$ST/boots.log" 2>/dev/null; echo "$(date '+%F %T') up $(up) s: $*"; } > "$ST/boots.log.new" 2>/dev/null &&
        mv -f "$ST/boots.log.new" "$ST/boots.log" 2>/dev/null
}
set_pending() {   # the guard's count of unconfirmed boots
    if [ "$1" = 0 ]; then rm -f "$ST/pending"; else echo "$1" > "$ST/pending"; fi
    sync
}
trip() {       # REASON: 08 switched off until install.sh runs again
    mkdir -p "$ST" 2>/dev/null
    echo "$(date '+%F %T'): $1" > "$ST/tripped"
    sync
}
svc_pid() {    # UNIT -> its main process while it runs (by systemd's MainPID: parkaid renames its threads)
    sp=$(systemctl show --no-pager -p MainPID "$1" 2>/dev/null | sed -n 's/^MainPID=//p')
    case "$sp" in ''|0|*[!0-9]*) return 0 ;; esac
    [ -d "$R/proc/$sp" ] && echo "$sp"
}
stamp() {      # UNIT -> when it started last (0: not on this boot) - for the recovery units
    systemctl show --no-pager -p InactiveExitTimestampMonotonic "$1" 2>/dev/null | sed -n 's/^InactiveExitTimestampMonotonic=//p'
}
words() {      # the WORDS of the config (its last WORDS line), nothing when there is none
    tr -d '\r' < "$D/config" 2>/dev/null | sed -n 's/^WORDS="\([^"]*\)"[[:space:]]*$/\1/p' | tail -n 1
}
words_bad() {  # WORDS -> what makes them unusable (nothing when they are usable)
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
full_of() {    # WORDS -> 1 when our library takes them as full=1 (its last full=, a number not 0), else 0
    set -f
    fo=0
    for fo_w in $1; do
        case "$fo_w" in
            full=*) fo_v=${fo_w#full=}; fo_v=${fo_v%%[!0-9]*}
                    fo=0; case "$fo_v" in *[1-9]*) fo=1 ;; esac ;;
        esac
    done
    set +f
    echo "$fo"
}
qml_off() {    # our QML taken off the camera screen's path (lazily when it is in use); 1 when it stays
    qo_k=0
    while bound && [ "$qo_k" -lt 4 ]; do
        umount "$QML" 2>/dev/null || umount -l "$QML" 2>/dev/null
        qo_k=$((qo_k + 1))
    done
    ! bound
}

mkdir -p "$TMPD" 2>/dev/null

# ============================================================================
if [ "$MODE" = boot ]; then
say "start (pid $$)"

# ---- 0. switched off? the boot guard -------------------------------------------------
if [ -e "$D/DISABLED" ]; then
    say "DISABLED - nothing done, this boot is stock"; record "DISABLED - stock"; exit 0
fi
if [ -e "$ST/tripped" ]; then
    say "!! switched off: $(cat "$ST/tripped" 2>/dev/null) - stock (run install.sh to try again)"
    record "switched off - stock"; exit 0
fi
if [ -e "$MARK" ]; then
    say "08 is applied on this boot already ($(cat "$MARK" 2>/dev/null)) - nothing done"; exit 0
fi
n=$(cat "$ST/pending" 2>/dev/null)
case "$n" in ''|*[!0-9]*) n=0 ;; esac
if [ "$n" -ge "$GUARD_MAX" ]; then
    trip "$n boots in a row with 08 were not confirmed (parkaid - with full=1 also DriveApplication - alive at $CONFIRM_AT s of uptime, no failure)"
    say "!! boot guard: $n boots in a row with 08 were not confirmed - 08 switched itself OFF; stock from now on (run install.sh to try again)"
    record "guard: switched off now ($n unconfirmed boots) - stock"
    exit 0
fi

# ---- 1. the words of the config ---------------------------------------------------------
W=$(words)
bad=$(words_bad "$W")
if [ -n "$bad" ]; then
    say "!! $bad ($D/config) - nothing done, this boot is stock"
    record "config: $bad - stock"
    exit 0
fi
FULL=$(full_of "$W")
u=$(words_unknown "$W")
[ -n "$u" ] && say "words our library does not know (it ignores them): $u"

# ---- 2. too late? parkaid - with full=1 also DriveApplication - must start after us ------
late=""
[ -n "$(svc_pid "$CAM")" ] && late="parkaid"
[ "$FULL" = 1 ] && [ -n "$(svc_pid "$APP")" ] && late="$late${late:+ and }DriveApplication"
if [ -n "$late" ]; then
    say "!! $late already running - too late for this boot, nothing done"
    record "too late ($late running) - stock"
    exit 0
fi

# ---- 3. every file checked before anything is done ----------------------------------------
fail=
same "$OURLIB" "$D/payload.md5" libnacu08cam.so || fail="$fail our-library"
if same "$D/stock.md5" "$D/payload.md5" stock.md5; then
    c=0
    while read -r s f; do
        [ -n "$f" ] || continue
        [ "$f" = "$QPATH" ] && continue        # the stock QML: only with full=1, below
        c=$((c + 1))
        [ "$(md5 "$R$f")" = "$s" ] || fail="$fail stock-${f##*/}"
    done < "$D/stock.md5"
    [ "$c" = 5 ] || fail="$fail stock-list"
else
    fail="$fail stock-list"
fi
if [ "$FULL" = 1 ]; then
    same "$OURQML" "$D/payload.md5" DRIVE_0158SkinLogic.qml || fail="$fail our-QML"
    if bound; then
        fail="$fail QML-already-mounted"
    else
        same "$QML" "$D/stock.md5" "$QPATH" || fail="$fail stock-QML"
    fi
fi
if [ -n "$fail" ]; then
    say "!! checks failed:$fail - nothing done, this boot is stock"
    record "checks failed:$fail - stock"
    exit 0
fi

# ---- 4. this boot counts for the guard from here on --------------------------------------
set_pending $((n + 1))
undo() {       # everything of this boot taken off; 1 when our QML stays
    rm -f "$SWITCH" "$SWITCH.new" "$MARK"
    qml_off || { say "!! our QML cannot be taken off $QPATH - a reboot does it"; return 1; }
    return 0
}
trap 'say "!! stopped by a signal - everything taken off"; undo; set_pending "$n"; record "stopped by a signal - stock"; exit 1' TERM INT HUP
giveup() {     # REASON: everything taken off, the boot goes on stock and is not counted
    say "!! $1 - everything taken off, this boot is stock"
    undo
    set_pending "$n"
    record "$1 - stock"
    exit 0
}

# ---- 5. full=1: our QML over the stock one (a bind mount from this folder) ---------------
if [ "$FULL" = 1 ]; then
    mount -o bind "$OURQML" "$QML" || giveup "cannot lay our QML over the camera screen's"
    bound || giveup "no mount at $QPATH after the bind mount"
    same "$QML" "$D/payload.md5" DRIVE_0158SkinLogic.qml || giveup "$QPATH does not read our QML after the bind mount"
fi

# ---- 6. the switch: our library in parkaid reads it when parkaid starts ------------------
if ! { printf 'on %s\n' "$W" > "$SWITCH.new" && chmod 644 "$SWITCH.new" && mv -f "$SWITCH.new" "$SWITCH"; }; then
    rm -f "$SWITCH.new"
    giveup "cannot write the switch $SWITCH"
fi
[ "$(cat "$SWITCH" 2>/dev/null)" = "on $W" ] || giveup "the switch $SWITCH does not read what was written"

# ---- 7. the mark of this boot, for the guard -----------------------------------------------
mkdir -p "$RUN" 2>/dev/null && echo "full=$FULL at $(up) s: on $W" > "$MARK" || giveup "cannot write $MARK"
trap - TERM INT HUP
if [ "$FULL" = 1 ]; then q=" and our QML on the camera screen"; else q=""; fi
say "done: the switch \"on $W\"$q - parkaid and DriveApplication start next; a reboot puts everything back"
record "applied (full=$FULL; unconfirmed boots: $((n + 1)))"
exit 0
fi

# ============================================================================
# guard: confirms the boot, then watches parkaid (and with full=1 DriveApplication)
[ -f "$MARK" ] || exit 0                   # this boot applied nothing: nothing to confirm or watch
FULL=0
case "$(cat "$MARK" 2>/dev/null)" in full=1*) FULL=1 ;; esac
SLEEP=${NACU08_SLEEP:-1}
ROUNDS=${NACU08_ROUNDS:-0}                 # 0: until the NAC goes down (tests: a number of rounds)
if [ "$FULL" = 1 ]; then what="parkaid and DriveApplication"; else what="parkaid"; fi
say "watching $what (pid $$)"
cp=""; ap=""                               # their main processes, as last seen
cq=0; aq=0                                 # rounds without a live one of them (systemd is asked less often then)
cs=""; as=""                               # when their recovery units started last (taken when a process is first seen)
fails=0; afails=0; decided=0; told=0; k=0
failed() {     # WHAT: one more failure on this boot
    fails=$((fails + 1))
    echo "$fails" > "$FAILF" 2>/dev/null
    say "!! failure $fails of $FAIL_MAX on this boot: $1"
    record "failure $fails of $FAIL_MAX: $1"
}
while :; do
    k=$((k + 1))
    U=0; { read -r U U2 < "$R/proc/uptime"; } 2>/dev/null; U=${U%%.*}
    case "$U" in ''|*[!0-9]*) U=0 ;; esac
    PRB=0; [ -e "$PROBE" ] && PRB=1
    # ---- parkaid: a new main process? (systemd is asked only when ours is gone or unknown)
    if [ -z "$cp" ] || [ ! -d "$R/proc/$cp" ]; then
        cq=$((cq + 1))
        if [ "$cq" -le 15 ] || [ $((cq % 10)) = 0 ]; then
            np=$(svc_pid "$CAM")
            if [ -n "$np" ] && [ "$np" != "$cp" ]; then
                ns=$(stamp "$CAMREC")
                case "$ns" in ''|*[!0-9]*) ns=$cs ;; esac     # no answer from systemd: as before
                if [ -z "$cp" ]; then
                    say "parkaid runs (pid $np)"
                elif [ "$PRB" = 1 ]; then
                    say "parkaid runs again (pid $cp -> $np) - the bench probe of 08 runs: not counted"
                elif [ -n "$cs" ] && [ "$ns" != "$cs" ]; then
                    failed "parkaid restarted by the NAC's recovery at $U s (pid $cp -> $np)"
                else
                    say "parkaid runs again (pid $cp -> $np), not restarted by the recovery - not counted"
                fi
                cp=$np; cs=$ns; cq=0
            fi
        fi
    fi
    # ---- DriveApplication (full=1: our QML is in it)
    if [ "$FULL" = 1 ] && { [ -z "$ap" ] || [ ! -d "$R/proc/$ap" ]; }; then
        aq=$((aq + 1))
        if [ "$aq" -le 15 ] || [ $((aq % 10)) = 0 ]; then
            np=$(svc_pid "$APP")
            if [ -n "$np" ] && [ "$np" != "$ap" ]; then
                ns=$(stamp "$APPREC")
                case "$ns" in ''|*[!0-9]*) ns=$as ;; esac     # no answer from systemd: as before
                if [ -z "$ap" ]; then
                    say "DriveApplication runs (pid $np)"
                elif [ "$PRB" = 1 ]; then
                    say "DriveApplication runs again (pid $ap -> $np) - the bench probe of 08 runs: not counted"
                elif [ -n "$as" ] && [ "$ns" != "$as" ]; then
                    afails=$((afails + 1))
                    failed "DriveApplication restarted by the NAC's recovery at $U s (pid $ap -> $np)"
                else
                    say "DriveApplication runs again (pid $ap -> $np), not restarted by the recovery - not counted"
                fi
                ap=$np; as=$ns; aq=0
            fi
        fi
    fi
    # ---- too many failures: 08 off at once
    if [ "$fails" -ge "$FAIL_MAX" ]; then
        trip "$fails failures of $what on one boot with 08 (restarts by the NAC's recovery)"
        rm -f "$SWITCH" "$SWITCH.new"
        q=""
        if [ "$afails" -gt 0 ] && [ "$PRB" = 0 ] && bound; then
            if qml_off; then q="; our QML taken off the camera screen"
            else q="; !! our QML could NOT be taken off (a reboot does it)"; fi
        fi
        say "!! $fails failures on this boot - 08 switched itself OFF: the switch taken away (our library changes nothing within a second)$q; stock from the next boot (run install.sh to try again)"
        record "switched off: $fails failures - the switch taken away$q"
        exit 0
    fi
    # ---- the boot confirmed: alive at CONFIRM_AT s of uptime, no failure
    if [ "$decided" = 0 ] && [ "$U" -ge "$CONFIRM_AT" ]; then
        if [ "$fails" -gt 0 ]; then
            decided=1
            say "!! not confirmed: $fails failure(s) on this boot"
            record "not confirmed: $fails failure(s)"
        elif [ -n "$cp" ] && [ -d "$R/proc/$cp" ] && { [ "$FULL" = 0 ] || { [ -n "$ap" ] && [ -d "$R/proc/$ap" ]; }; }; then
            decided=1
            set_pending 0
            lib=no; grep -q libnacu08cam "$R/proc/$cp/maps" 2>/dev/null && lib=yes
            if [ "$FULL" = 1 ]; then
                seen=no; awk -v p="$QPATH" '$5 == p { f = 1 } END { exit !f }' "$R/proc/$ap/mountinfo" 2>/dev/null && seen=yes
                a=", DriveApplication pid $ap (sees our QML: $seen)"
            else
                a=""
            fi
            say "healthy at $U s: parkaid pid $cp (our library in it: $lib)$a - the boot guard count is cleared"
            record "confirmed: parkaid with our library: $lib$a"
        elif [ "$U" -ge 180 ] && [ "$told" = 0 ]; then
            told=1
            say "!! not confirmed yet at $U s: parkaid ${cp:-not running}$([ "$FULL" = 1 ] && echo ", DriveApplication ${ap:-not running}")"
            record "not confirmed yet at $U s"
        fi
    fi
    [ "$ROUNDS" -gt 0 ] && [ "$k" -ge "$ROUNDS" ] && break
    sleep "$SLEEP"
done
exit 0
