#!/bin/sh
# ============================================================================
# NAC UNCHAINED - framework boot hook (version 3: the exit code tells that a
# part failed, a grown log keeps its newest half; version 2, 21.11: + the
# shared LD_PRELOAD list)
#
# Runs once at every boot (nac-unchained.service). Calls the
# feature-apply.sh of every installed feature in
# /opt/nac-unchained/features/*/ . Each feature-apply.sh is idempotent,
# never blocks boot, and handles its own on/off state: a file named
# DISABLED next to it means "remove my hooks from /etc".
# At the end preload-sync.sh makes the shared LD_PRELOAD drop-ins match the
# parts of the features (it changes nothing when they already match).
# Exit code 1 when something failed, for a run by hand: the unit ignores it
# (ExecStart=-), nothing of a start of the NAC depends on it.
# ============================================================================
BASE=${NACU_ROOT:-}/opt/nac-unchained
LOG=${NACU_TMP:-/tmp}/nac-unchained.log
MAXLOG=131072

if [ -f "$LOG" ] && [ "$(wc -c < "$LOG")" -gt "$MAXLOG" ]; then
    { tail -c $((MAXLOG / 2)) "$LOG" > "$LOG.new" && cat "$LOG.new" > "$LOG"; } 2>/dev/null || : > "$LOG"
    rm -f "$LOG.new"
fi
FAILED=0
log() { echo "$(date '+%F %T') [boot-apply] $*" >> "$LOG"; }

log "=== start ==="
for f in "$BASE"/features/*/feature-apply.sh; do
    [ -r "$f" ] || continue
    name=$(basename "$(dirname "$f")")
    log "apply $name"
    /bin/sh "$f" >> "$LOG" 2>&1 || { log "  $name -> rc=$? (continuing)"; FAILED=1; }
done
if [ -r "$BASE/preload-sync.sh" ]; then
    log "preload-sync"
    /bin/sh "$BASE/preload-sync.sh" >> "$LOG" 2>&1 || { log "  preload-sync -> rc=$? (continuing)"; FAILED=1; }
fi
log "=== done ==="
exit $FAILED
