#!/bin/sh
# ============================================================================
# NAC UNCHAINED - a dropped telnet or SSH link must not cut a script in the
# middle of its writing, and two writing runs must not meet: one that goes on
# after a drop can still be at work when the same command is typed again, and
# both use the same temporary files.
# Sourced by every install.sh and uninstall.sh right before their first write:
#     nacu_hold NAME   takes the lock (or stops here: another run has it); from
#                      here on the hang-up is ignored. On a terminal, what the
#                      script says goes into /tmp/nacu-NAME.log and is shown
#                      when it is done: writing to a terminal that is gone
#                      fails, and steps that follow one another would stop there
#     nacu_show        the writing is over: the lock is given back and those
#                      lines go to the terminal (before a question; also done
#                      by itself when the script ends)
# and by install-all.sh / uninstall-all.sh, which hold the lock for all their
# features: nacu_lock, nacu_unlock.
# Without a terminal (output into a file or a pipe) the output goes where it
# went before; a pipe to the other end of a dropped link can still cut such a
# run. NACU_ON_TTY=1: install-all.sh / uninstall-all.sh had a terminal (after a
# dropped one that cannot be found out any more).
# ============================================================================
NACU_HELD=0
NACU_LOCK_MINE=
nacu_lock() {       # NACU_LOCKED=1: the run that started this one has the lock
    [ "${NACU_LOCKED:-}" = 1 ] && return 0
    nl=${NACU_TMP:-/tmp}/nacu-scripts.lock       # /tmp is RAM: a reboot clears it
    if ! mkdir "$nl" 2>/dev/null; then
        [ -d "$nl" ] || return 0                 # no lock can be made: no reason to refuse
        np=$(cat "$nl/pid" 2>/dev/null)
        [ -n "$np" ] || { sleep 1; np=$(cat "$nl/pid" 2>/dev/null); }
        if [ -n "$np" ] && kill -0 "$np" 2>/dev/null; then
            echo "[NAC UNCHAINED] ERROR: another install or uninstall is still running (process $np). Nothing done."
            echo "[NAC UNCHAINED] Wait until it has ended (${NACU_TMP:-/tmp}/nacu-*.log tells what it did), then run this again."
            exit 1
        fi
        rm -rf "$nl"                             # left by a run that was killed
        mkdir "$nl" 2>/dev/null || return 0
    fi
    (echo $$ > "$nl/pid") 2>/dev/null
    NACU_LOCK_MINE=$nl
    export NACU_LOCKED=1
    trap nacu_end 0
    trap 'exit 130' INT
    trap 'exit 143' TERM
}
nacu_unlock() {
    [ -n "$NACU_LOCK_MINE" ] || return 0
    rm -rf "$NACU_LOCK_MINE"
    NACU_LOCK_MINE=
    unset NACU_LOCKED
}
nacu_show() {
    nacu_unlock
    [ "$NACU_HELD" = 1 ] || return 0
    NACU_HELD=0
    exec 1>&3 2>&4 3>&- 4>&-
    cat "$NACU_LOG" 2>/dev/null
}
nacu_end() {        # the end of the script. The opened pack goes too (_framework/open.sh): the trap here takes the place of its own
    [ -n "${NACU_OPEN_DIR:-}" ] && nacu_open_clean
    nacu_show
}
nacu_hold() {
    NACU_LOG=${NACU_TMP:-/tmp}/nacu-$1.log
    nh_tty=0
    if [ -t 1 ] || [ "${NACU_ON_TTY:-}" = 1 ]; then nh_tty=1; fi
    trap '' HUP
    NACU_HOLD_ON=1                               # open.sh: leave the traps to us (an uninstall opens its pack after this)
    nacu_lock
    [ "$nh_tty" = 1 ] || return 0
    # a real write: an empty file can be made on a full /tmp, and what was said would be lost
    (echo > "$NACU_LOG") 2>/dev/null || return 0
    echo "[NAC UNCHAINED] writing: it goes on even if the connection drops. What it says follows when it is done"
    echo "[NAC UNCHAINED] (after a dropped connection: cat $NACU_LOG)"
    exec 3>&1 4>&2 > "$NACU_LOG" 2>&1
    NACU_HELD=1
    trap nacu_end 0
    trap 'exit 130' INT
    trap 'exit 143' TERM
}
