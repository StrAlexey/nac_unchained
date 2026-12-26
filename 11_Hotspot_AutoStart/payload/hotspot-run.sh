#!/bin/sh
# ============================================================================
# NAC UNCHAINED - 11 Hotspot at the start - hotspot-run.sh (version 2, 26.12: number 11, it was 12; up to
# 24.12 this was a part of feature 02)
# Started by nacu-hotspot.service with every start of the NAC. It switches the NAC's
# own Wi-Fi hotspot on once and ends:
#  - it waits until the NAC has made its own choice for its Wi-Fi (hs_ready): the
#    Wi-Fi manager says it is on, or the NAC's Internet application has run for
#    HOTSPOT_SETTLE seconds, or the whole start-up is over;
#  - a hotspot that is on already is left as it is;
#  - the NAC's Wi-Fi off altogether: it is switched on first (WIFIManager.Enable),
#    without it there is no hotspot;
#  - the NAC's client of a home network on: it is switched off first, the way the
#    menu does it (connman's Wi-Fi switch) - the NAC cannot run both.
#    HOTSPOT_CLIENT=0: then nothing is done;
#  - then the call the NAC's menu makes (ApEnable), up to 3 times;
#  - HOTSPOT_MAX seconds after the Wi-Fi was ready it stops trying.
# The empty file /tmp/nacu11-done says that it is settled for this start of the NAC: a
# hotspot switched off in the menu later stays off until the next start.
# No setting of the NAC is written and no name, password or address is read.
# Log: /tmp/nacu11-hotspot.log
# NACU_ROOT / NACU_TMP / NACU_STEP / NACU_LOOKS: only for the mock test.
# ============================================================================
D=$(cd "$(dirname "$0")" && pwd)
R=${NACU_ROOT:-}
T=${NACU_TMP:-/tmp}
HOTSPOT_CLIENT=1        # 1: the NAC's client of a home network is switched off for it first; 0: with the client on nothing is done
HOTSPOT_SETTLE=10       # seconds the hotspot and the client must have been off by then: the NAC's own turn
HOTSPOT_AGAIN=20        # seconds after the call without a hotspot: the call again, 3 calls at most
HOTSPOT_WAIT=60         # seconds the hotspot gets to come up after the last call
HOTSPOT_MAX=180         # seconds after the Wi-Fi was ready: no more tries
[ -r "$D/config" ] && eval "$(tr -d '\r' < "$D/config")"     # it may have been edited on Windows
[ "$HOTSPOT_CLIENT" = 0 ] || HOTSPOT_CLIENT=1
case "$HOTSPOT_SETTLE" in ''|*[!0-9]*) HOTSPOT_SETTLE=10 ;; esac
case "$HOTSPOT_AGAIN" in ''|*[!0-9]*|0) HOTSPOT_AGAIN=20 ;; esac
case "$HOTSPOT_WAIT" in ''|*[!0-9]*|0) HOTSPOT_WAIT=60 ;; esac
case "$HOTSPOT_MAX" in ''|*[!0-9]*|0) HOTSPOT_MAX=180 ;; esac

LOG=$T/nacu11-hotspot.log
MARK=$T/nacu11-done                     # the hotspot of this start of the NAC is settled: never twice
WIFI_DEST=com.contiautomotive.WIFI.MgrService
WIFI_OBJ=/com/contiautomotive/WIFI/WIFIObject
CLIENT_IF=unifi0                        # the NAC's own client of a home network
STARTUP_MARK=$R/run/luc_startup_finished   # written by the NAC when its own start-up is over
STARTUP_MAX=180                         # seconds after the start of the NAC: go on without the mark
STEP=${NACU_STEP:-5}                    # seconds between two looks
LOOKS=${NACU_LOOKS:-0}                  # only for the mock test: end after so many looks

[ -e "$D/DISABLED" ] && exit 0
[ -e "$MARK" ] && exit 0                # done for this start of the NAC already
log() { echo "$(date -u +%T) $*" >> "$LOG"; }
now() {         # whole seconds since the NAC started (read by the shell itself: no program is started)
    nw_up=""
    { read -r nw_up nw_rest < "$R/proc/uptime"; } 2>/dev/null
    echo "${nw_up%%.*}"
}

comm_of() {     # PID -> co_c: its command name, read by the shell itself (empty when it is gone)
    co_c=""
    { read -r co_c < "$R/proc/$1/comm"; } 2>/dev/null
}

hs_wm() {   # -> k_wm: the pid of the Wi-Fi manager, "" when none runs. Directly, never in $(...)
    if [ -n "$k_wm" ]; then
        comm_of "$k_wm"
        [ "$co_c" = wifimgr ] && return 0
        k_wm=""
    fi
    for kw_p in "$R"/proc/[0-9]*; do
        comm_of "${kw_p##*/}"
        [ "$co_c" = wifimgr ] && { k_wm=${kw_p##*/}; return 0; }
    done
    return 1
}

hs_ap() {   # -> k_v: the Wi-Fi manager's number for its hotspot (30 on, 31 off), "" without a clear answer
    k_v=$(dbus-send --system --print-reply --reply-timeout=2000 --dest=$WIFI_DEST $WIFI_OBJ com.contiautomotive.WIFIManager.GetApStatus 2>/dev/null |
        awk '/^method return/ { ok = 1 } ok && /int32/ { print $2; exit }')
    case "$k_v" in 30|31) ;; *) k_v="" ;; esac
}

hs_client() {   # -> 0 the NAC's client interface is up, 1 it is down, 2 not known; k_cf: its flags as read
    k_cf=""
    { read -r k_cf < "$R/sys/class/net/$CLIENT_IF/flags"; } 2>/dev/null
    case "$k_cf" in 0x*) ;; *) k_cf=none; return 2 ;; esac
    case "${k_cf#0x}" in ''|*[!0-9a-fA-F]*) k_cf=none; return 2 ;; esac
    [ $(( $k_cf & 1 )) = 1 ] && return 0       # IFF_UP
    return 1
}

boot_end() {    # the hotspot of this start of the NAC is settled: never touched again before a restart of the NAC
    k_boot=0; : > "$MARK"
    [ -z "$1" ] || log "$1"
}

hs_w() {    # -> k_w: the Wi-Fi manager's number for itself (25 on, 26 off, 38 busy), "" without an answer
    k_w=$(dbus-send --system --print-reply --reply-timeout=2000 --dest=$WIFI_DEST $WIFI_OBJ com.contiautomotive.WIFIManager.GetStatus 2>/dev/null |
        awk '/^method return/ { ok = 1 } ok && /int32/ { print $2; exit }')
}

hs_ready() { # -> 0 the NAC has made its own choice for its Wi-Fi: from then on the keeper may act (k_bup). By events, not by
                #    the clock: the Wi-Fi manager says it is on; or - with the Wi-Fi off it never does, its service does not even
                #    run - the NAC's Internet application, which makes that choice, has run for SETTLE seconds. Else the end of
                #    the whole start-up, some 30 s later
    [ -z "$k_bup" ] || return 0
    [ -z "$k_wm" ] || hs_w
    if [ -e "$STARTUP_MARK" ] || [ "$k_t" -ge "$STARTUP_MAX" ]; then :
    elif [ -n "$k_wm" ] && [ "$k_w" = 25 ]; then :
    else
        if [ -z "$k_bia" ]; then
            for kr_p in "$R"/proc/[0-9]*; do
                comm_of "${kr_p##*/}"
                case "$co_c" in InternetApplica*) k_bia=$k_t; break ;; esac
            done
        fi
        [ -n "$k_bia" ] && [ $((k_t - k_bia)) -ge "$HOTSPOT_SETTLE" ] || return 1
    fi
    k_bup=$k_t
}

hs_boot() { # the hotspot after a start of the NAC; k_v as just read
    k_w=""
    if [ "$k_v" = 30 ]; then
        if [ -n "$k_bask" ]; then boot_end "on, $((k_t - k_bask)) s after the call"
        else boot_end "it is on already - nothing was done"; fi
        return
    fi
    hs_ready || return
    if [ -n "$k_bask" ]; then                  # asked: it gets HOTSPOT_WAIT seconds
        if [ $((k_t - k_bask)) -ge "$HOTSPOT_AGAIN" ] && [ "$k_v" = 31 ] && [ "$k_ban" -lt 3 ]; then
            hs_client; if [ $? = 1 ]; then k_bask=""; k_boff=$((k_t - HOTSPOT_SETTLE)); fi     # asked again below
        fi
        [ -z "$k_bask" ] || [ $((k_t - k_bask)) -lt "$HOTSPOT_WAIT" ] ||
            boot_end "!! still not on $((k_t - k_bask)) s after the call - left alone"
        [ -z "$k_bask" ] || return
    fi
    if [ $((k_t - k_bup)) -ge "$HOTSPOT_MAX" ]; then
        boot_end "not switched on in $HOTSPOT_MAX s ($k_bwhy) - left alone"; return
    fi
    hs_client; k_c=$?
    # the Wi-Fi service itself first: 25 = on. When it is off (26: Wi-Fi switched off in the menu, or by
    # the step below at the last start - the NAC remembers it), it takes ApEnable but starts no hotspot
    # or says "not ready". When it has been off since the start of the NAC, even the question about the
    # hotspot gets an error, and there may be no client interface yet (in a car, 24.12).
    # Enable brings it to 25 in about 15 s, with the client on
    [ -n "$k_w" ] || hs_w
    if [ "$k_w" != 25 ]; then
        [ -n "$k_bwo" ] || k_bwo=$k_t
        if [ "$k_c" != 0 ]; then               # the client down or not there: the Wi-Fi is off
            k_boff=""; k_bcl=""; k_bwhy="the Wi-Fi service is not on (state ${k_w:-not known})"
            [ $((k_t - k_bwo)) -ge "$HOTSPOT_SETTLE" ] && [ "$k_ben" -lt 3 ] || return
            [ -z "$k_bea" ] || [ $((k_t - k_bea)) -ge "$HOTSPOT_AGAIN" ] || return
            k_o=$(dbus-send --system --print-reply --reply-timeout=5000 --dest=$WIFI_DEST $WIFI_OBJ com.contiautomotive.WIFIManager.Enable 2>&1)
            k_ben=$((k_ben + 1)); k_bea=$k_t
            # (not taken at the first try: also connman's switch, which the menu has beside it)
            [ "$k_ben" = 1 ] || dbus-send --system --print-reply --reply-timeout=20000 --dest=net.connman /net/connman/technology/wifi net.connman.Technology.SetProperty string:Powered variant:boolean:true >/dev/null 2>&1
            log "the NAC's Wi-Fi is off (state ${k_w:-not known}, hotspot ${k_v:-no answer}, client ${k_cf:-?}) - switched on first (time $k_ben of at most 3): $(echo "$k_o" | head -n 1 | cut -c1-90)"
            return
        fi
        [ $((k_t - k_bwo)) -ge 30 ] || return  # the client is up: the service is still busy with it
    else k_bwo=""; fi
    if [ "$k_v" != 31 ]; then k_boff=""; k_bwhy="the Wi-Fi manager gave no clear answer"; return; fi
    # how long a state has to last: with the client up the NAC has made its choice, and after a step of
    # our own nobody else is at it
    k_se=$HOTSPOT_SETTLE
    [ "$k_c" != 0 ] || [ "$k_se" -le 5 ] || k_se=5
    [ "$k_ben$k_bcn" = 00 ] || [ "$k_se" -le 3 ] || k_se=3
    if [ "$k_c" != 1 ]; then                   # up, or not known: never both at once
        k_boff=""
        if [ "$k_c" = 0 ]; then
            k_bwhy="the NAC's client of a home network is on"
            [ "$HOTSPOT_CLIENT" = 1 ] || [ "$k_ben" -gt 0 ] || return    # (switched on by us: off again)
            # the client off first, the way the NAC's menu does it: connman's Wi-Fi switch (Powered). Not
            # the Wi-Fi manager's own Disable: after that it takes ApEnable but starts no hotspot (in a car,
            # 24.12). connman may answer with a timeout although the client goes off: the interface decides.
            # The hotspot follows at a later look, once the client has been down for SETTLE seconds
            [ -n "$k_bcl" ] || k_bcl=$k_t
            [ $((k_t - k_bcl)) -ge "$k_se" ] && [ "$k_bcn" -lt 3 ] || return
            k_bcn=$((k_bcn + 1))
            k_o=$(dbus-send --system --print-reply --reply-timeout=20000 --dest=net.connman /net/connman/technology/wifi net.connman.Technology.SetProperty string:Powered variant:boolean:false 2>&1)
            k_bcl=$(now); case "$k_bcl" in ''|*[!0-9]*) k_bcl=$k_t ;; esac
            if hs_client; then log "!! the NAC's client of a home network is still on after the call to switch it off (time $k_bcn of at most 3): $(echo "$k_o" | head -n 1 | cut -c1-120)"
            else log "the NAC's client of a home network was on - switched off, the hotspot follows"; fi
        else k_bwhy="the state of the NAC's client is not known"; fi
        return
    fi
    k_bcl=""
    [ -n "$k_boff" ] || k_boff=$k_t
    [ $((k_t - k_boff)) -ge "$k_se" ] || return
    k_o=$(dbus-send --system --print-reply --reply-timeout=5000 --dest=$WIFI_DEST $WIFI_OBJ com.contiautomotive.WIFIManager.ApEnable 2>&1)
    case "$k_o" in
    "method return"*) log "switched on (ApEnable, the call the NAC's menu makes), $k_t s after the start of the NAC" ;;
    *"already enabled"*) log "the Wi-Fi manager says it is already being switched on" ;;
    *"not ready"*) k_bwhy="the Wi-Fi manager was not ready"; return ;;      # asked again at the next look
    *) log "!! the call got no clear answer - waiting up to $HOTSPOT_WAIT s for the hotspot" ;;
    esac
    k_bask=$k_t; k_ban=$((k_ban + 1))
}

hs_nowm() { # the same while no Wi-Fi manager has run since the start of the NAC: a call to it starts its service
    k_w=""; hs_ready || return
    if [ $((k_t - k_bup)) -ge "$HOTSPOT_MAX" ]; then
        boot_end "not switched on in $HOTSPOT_MAX s ($k_bwhy) - left alone"; return
    fi
    [ "$k_ben" -lt 3 ] || return
    [ -z "$k_bea" ] || [ $((k_t - k_bea)) -ge "$HOTSPOT_AGAIN" ] || return
    k_o=$(dbus-send --system --print-reply --reply-timeout=10000 --dest=$WIFI_DEST $WIFI_OBJ com.contiautomotive.WIFIManager.Enable 2>&1)
    k_ben=$((k_ben + 1)); k_bea=$k_t
    log "the NAC's Wi-Fi manager does not run - started and switched on first (time $k_ben of at most 3): $(echo "$k_o" | head -n 1 | cut -c1-90)"
}

log "started (version 1): the hotspot is switched on as soon as the NAC's Wi-Fi is ready, if it is off$([ "$HOTSPOT_CLIENT" = 1 ] && echo "; the NAC's client of a home network is switched off for it" || echo " and the NAC's client of a home network too")"
k_wm=""; k_old=""; k_boot=1; k_n=0
k_bup=""; k_boff=""; k_bask=""; k_bcl=""; k_bcn=0; k_ban=0; k_ben=0; k_bea=""; k_bwo=""; k_bia=""; k_bwhy="the Wi-Fi manager did not run"
while :; do
    k_n=$((k_n + 1)); k_v=""
    k_t=$(now); case "$k_t" in ''|*[!0-9]*) k_t=0 ;; esac
    if hs_wm; then
        if [ -n "$k_old" ] && [ "$k_wm" != "$k_old" ]; then k_bask=""; k_boff=""; fi     # the Wi-Fi service was restarted
        k_old=$k_wm
        hs_ap; hs_boot
    elif [ -z "$k_old" ]; then hs_nowm
    elif hs_ready && [ $((k_t - k_bup)) -ge "$HOTSPOT_MAX" ]; then
        boot_end "not switched on in $HOTSPOT_MAX s (the Wi-Fi manager is gone) - left alone"
    fi
    [ "$k_boot" = 1 ] || exit 0
    [ "$LOOKS" -gt 0 ] && [ "$k_n" -ge "$LOOKS" ] && exit 0
    if [ -n "$k_bup" ] && [ "$STEP" -gt 2 ]; then sleep 2; else sleep "$STEP"; fi      # (ready: the phone is waiting for it)
done
