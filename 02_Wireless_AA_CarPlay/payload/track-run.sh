#!/bin/sh
# ============================================================================
# NAC UNCHAINED - 02 Wireless Android Auto / CarPlay - track-run.sh (version 1, 26.12)
# The track of a wireless CarPlay session (title, artist, album, cover) for the
# Music app and the instrument cluster, as with an iPhone on a cable.
# The iPhone tells the track over a channel inside the CarPlay session that the
# stock NAC leaves unused. libnacu02trk.so (in the CarPlay service) joins that
# channel to a terminal; this script starts a second copy of the NAC's own
# /usr/bin/ipod-player on it (with libnacu02trkp.so, which asks for the track the
# way the cable does). The media service finds the player by itself.
# Started and stopped by wireless-cp-run.sh (CP_TRACK=1 in the config, the default);
# it runs the player only while the iPhone answers on that channel, at most
# CP_TRACK_TRIES times for one session. No stock file is changed.
#     sh track-run.sh         run (the watcher does this)
#     sh track-run.sh --known 0 when this NAC's receiver and player are known ones
# Log: /tmp/nacu02-track.log (states only, no titles; kept under 32 KB).
# NACU_ROOT / NACU_TMP / NACU_TRACK_LOOPS: only for tests on a PC.
# ============================================================================
R=${NACU_ROOT:-}
T=${NACU_TMP:-/tmp}
D=$R/opt/nac-unchained/features/02-wireless-aa
LOG=$T/nacu02-track.log
STATE=$T/nacu02-trk.state       # written by libnacu02trk.so: 1 = the iPhone answers, 0 = no session
PTS=$T/nacu02-trk.pts           # the terminal of that library (a link)
ONF=$T/nacu02-trk.on            # while it is there the library greets the iPhone
PLOG=$T/nacu02-trkp.log
PLAYER=$R/usr/bin/ipod-player
DEV=nacu_track                  # our player's name for the media service (wireless-cp-run.sh knows it)
# firmware 44.06.44.22 - both libraries work only with these files
RECEIVER_MD5S="e57a4f9d929fcae6952f7523e10549dc"
PLAYER_MD5S="4ca7fe2a3eb764ceeefadf3fce0172de"
CP_TRACK_COVER=1
CP_TRACK_TRIES=6
[ -r "$D/config" ] && eval "$(tr -d '\r' < "$D/config")"
case "$CP_TRACK_TRIES" in ''|*[!0-9]*) CP_TRACK_TRIES=6 ;; esac

known() {
    kn_r=$(md5sum "$R/usr/lib/cinemo/libNmeCarPlay.so" 2>/dev/null | cut -c1-32)
    kn_p=$(md5sum "$PLAYER" 2>/dev/null | cut -c1-32)
    [ -n "$kn_r" ] && [ -n "$kn_p" ] || return 1
    case " $RECEIVER_MD5S " in *" $kn_r "*) ;; *) return 1 ;; esac
    case " $PLAYER_MD5S " in *" $kn_p "*) ;; *) return 1 ;; esac
}
if [ "$1" = --known ]; then known; exit; fi

log() {
    if [ "$(wc -c < "$LOG" 2>/dev/null || echo 0)" -gt 32768 ]; then tail -n 100 "$LOG" > "$LOG.new" 2>/dev/null && mv -f "$LOG.new" "$LOG"; fi
    echo "$(date +%H:%M:%S) $*" >> "$LOG"
}
ours() {        # the process number(s) of our player, nothing when it does not run
    for ou_p in $(pidof ipod-player); do
        tr '\000' '\n' < "/proc/$ou_p/cmdline" 2>/dev/null | grep -q "^$DEV\$" && echo "$ou_p"
    done
    return 0
}
channel() {     # the iPhone answers on the channel, and the CarPlay service that says so still runs
    ch_s=0; { read -r ch_s < "$STATE"; } 2>/dev/null
    [ "$ch_s" = 1 ] || return 1
    for ch_p in $(pidof conn_DigitalIPodOut); do grep -q 'libnacu02trk\.so' "/proc/$ch_p/maps" 2>/dev/null && return 0; done
    return 1
}
player_on() {
    po_m=$(pidof mms); po_m=${po_m%% *}
    [ -n "$po_m" ] || { log "the media service does not run"; return 1; }
    po_t=$(readlink "$PTS" 2>/dev/null); [ -c "$po_t" ] || { log "no terminal of the CarPlay service"; return 1; }
    mv -f "$PLOG" "$PLOG.old" 2>/dev/null
    po_on=13; [ "$CP_TRACK_COVER" = 0 ] && po_on=5
    (   # the surroundings the media service gives its own players
        for po_v in PATH HOME USER LOGNAME LANG DBUS_SYSTEM_BUS_ADDRESS PULSE_RUNTIME_PATH PULSE_STATE_PATH XDG_RUNTIME_DIR; do
            po_x=$(tr '\000' '\n' < "/proc/$po_m/environ" | sed -n "s/^$po_v=//p")
            [ -n "$po_x" ] && export "$po_v=$po_x"
        done
        exec env TRK_ON=$po_on LD_PRELOAD="$D/libnacu02trkp.so" "$PLAYER" -d "$po_t" -s "$DEV" -t bluetooth -u "$DEV"
    ) > /dev/null 2>&1 < /dev/null &
    # it takes a while until the player is a process of that name: no second one meanwhile
    for po_i in 1 2 3 4 5 6 7 8 9 10; do [ -z "$(ours)" ] || return 0; [ "$STOP" = 0 ] || return 0; sleep 1; done
}
player_off() {
    pf_p=$(ours)
    [ -n "$pf_p" ] || return 0
    for pf_q in $pf_p; do kill "$pf_q" 2>/dev/null; done
    for pf_i in 1 2 3; do [ -n "$(ours)" ] || break; sleep 1; done
    for pf_q in $(ours); do kill -9 "$pf_q" 2>/dev/null; done
    rm -rf "${T:?}/mms/$DEV"
}

STOP=0
trap 'STOP=1' TERM INT
trap '' HUP
if ! known; then log "the CarPlay receiver or ipod-player of this NAC is not a known one - no track over the hotspot"; exit 0; fi
player_off
: > "$ONF"
log "started (version 1), cover: $([ "$CP_TRACK_COVER" = 0 ] && echo off || echo on)"
tries=0; n=0
while [ "$STOP" = 0 ]; do
    n=$((n + 1))
    if channel; then
        p=$(ours)
        if [ -n "$p" ] && grep -q -e 'core start: -' -e 'Unable to authenticate' "$PLOG" 2>/dev/null; then
            log "the player gave up - stopped"; player_off; p=""; rm -f "$PLOG"
        fi
        if [ -z "$p" ] && [ "$tries" -lt "$CP_TRACK_TRIES" ]; then
            tries=$((tries + 1)); log "the iPhone answers - our player starts (try $tries of $CP_TRACK_TRIES)"
            player_on
        fi
    else
        tries=0
        [ -z "$(ours)" ] || { player_off; log "the session is over - our player stopped"; }
    fi
    [ -n "$NACU_TRACK_LOOPS" ] && [ "$n" -ge "$NACU_TRACK_LOOPS" ] && break
    sleep 1
done
rm -f "$ONF"; player_off
log "stopped"
exit 0
