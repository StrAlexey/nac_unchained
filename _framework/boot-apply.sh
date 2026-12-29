#!/bin/sh
# ============================================================================
# NAC UNCHAINED - framework boot hook (version 3, 27.12: the shared LD_PRELOAD
# list first, when it is older than another drop-in of its service; version 2,
# 21.11: + the shared LD_PRELOAD list)
#
# Runs once at every boot (nac-unchained.service). Calls the
# feature-apply.sh of every installed feature in
# /opt/nac-unchained/features/*/ . Each feature-apply.sh is idempotent,
# never blocks boot, and handles its own on/off state: a file named
# DISABLED next to it means "remove my hooks from /etc".
# At the end preload-sync.sh makes the shared LD_PRELOAD drop-ins match the
# parts of the features (it changes nothing when they already match). It runs
# at the start too when a service has a drop-in newer than its list: 04 and 06
# have one of their own for the navigation. The list is read last, so a library
# of theirs that is not in it yet would not be loaded - and the navigation may
# start before the turn of these features below (seen on the bench: the turn of
# 06 at second 23, the navigation at 21).
# ============================================================================
BASE=${NACU_ROOT:-}/opt/nac-unchained
LOG=${NACU_TMP:-/tmp}/nac-unchained.log
MAXLOG=131072

[ -f "$LOG" ] && [ "$(wc -c < "$LOG")" -gt "$MAXLOG" ] && : > "$LOG"
log() { echo "$(date '+%F %T') [boot-apply] $*" >> "$LOG"; }

log "=== start ==="
for z in "${NACU_ROOT:-}"/etc/systemd/system/*.d/zz-nacu-preload.conf; do
    [ -f "$z" ] && [ -r "$BASE/preload-sync.sh" ] || continue
    for c in "${z%/*}"/*.conf; do
        [ "$c" -nt "$z" ] || continue
        log "preload-sync first: $c is newer than the shared list"
        /bin/sh "$BASE/preload-sync.sh" >> "$LOG" 2>&1 || log "  preload-sync -> rc=$? (continuing)"
        break 2
    done
done
for f in "$BASE"/features/*/feature-apply.sh; do
    [ -r "$f" ] || continue
    name=$(basename "$(dirname "$f")")
    log "apply $name"
    /bin/sh "$f" >> "$LOG" 2>&1 || log "  $name -> rc=$? (continuing)"
done
if [ -r "$BASE/preload-sync.sh" ]; then
    log "preload-sync"
    /bin/sh "$BASE/preload-sync.sh" >> "$LOG" 2>&1 || log "  preload-sync -> rc=$? (continuing)"
fi
log "=== done ==="
exit 0
