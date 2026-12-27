#!/bin/sh
# ============================================================================
# NAC UNCHAINED - remove several features in one go (version 2, 22.11: a dialog)
#     sh uninstall-all.sh          shows every installed feature - its name, what
#                                  it does, whether it is switched off - and asks
#                                  which to remove
#     sh uninstall-all.sh 03       removes these without asking (any combination,
#                                  any order; also one that is not installed -
#                                  its uninstaller then cleans up what it finds)
# Each feature is removed by its own uninstall.sh, exactly as when it is run
# alone; the others keep working. The shared framework goes with the last one.
# The uninstallers are told not to ask for a reboot and get no input at all, so
# none of them can stop the next one; ONE reboot question comes at the end.
# The names come from about.txt in the feature folders next to this script.
# An installed feature that this copy of the project no longer has (11 to 13 of
# this fork) is removed by the undo it brought along: its own feature-apply.sh.
# Exit code: 0 when every uninstaller that ran succeeded (also when nothing was
# chosen), 1 otherwise.
# NACU_ROOT is only for tests on a PC (empty on the NAC); there the reboot
# question is asked only with NACU_ASK_REBOOT=1.
# ============================================================================
HERE=$(cd "$(dirname "$0")" && pwd)
R=${NACU_ROOT:-}
BASE=$R/opt/nac-unchained
say() { echo "[NAC UNCHAINED] $*"; }
[ -n "$R" ] || [ "$(id -u)" = 0 ] || { echo "run as root" >&2; exit 1; }

has() {        # WORD LIST -> is WORD one of the words of LIST
    [ -n "$1" ] || return 1
    case " $2 " in *" $1 "*) return 0 ;; esac
    return 1
}
folder_of() { ls -d "$HERE/$1"_*/ 2>/dev/null | head -n 1; }     # NN -> its folder here, with the / at the end
about() {      # NN KEY -> the value from about.txt of that folder (nothing when there is none)
    ab_d=$(folder_of "$1")
    [ -n "$ab_d" ] && [ -f "${ab_d}about.txt" ] || return 0
    sed -n "s/^$2=//p" "${ab_d}about.txt" | head -n 1 | sed 's/[^ -~]//g'
}
installed_id() { ls "$BASE/features" 2>/dev/null | grep "^$1-" | head -n 1; }   # NN -> NN-name when installed
name_of() {    # NN -> the feature's name (from about.txt, the folder's name, or the name it is installed under)
    nm_v=$(about "$1" NAME)
    if [ -z "$nm_v" ]; then
        nm_d=$(folder_of "$1")
        if [ -n "$nm_d" ]; then nm_v=$(basename "$nm_d" | cut -c4- | tr '_' ' '); else nm_v=$(installed_id "$1" | cut -c4-); fi
    fi
    echo "$nm_v"
}
ask() {        # PROMPT -> ANSWER (only its printable characters: telnet may add a carriage return); 1 at the end of the input
    printf '%s' "$1"
    ANSWER=""
    if read -r ANSWER || [ -n "$ANSWER" ]; then
        ANSWER=$(printf '%s\n' "$ANSWER" | sed 's/[^ -~]//g')
        return 0
    fi
    echo
    return 1
}

show_list() {
    echo
    say "Installed on this NAC:"
    echo
    for sl_n in $ALL; do
        if [ -e "$BASE/features/$(installed_id "$sl_n")/DISABLED" ]; then sl_s="installed, switched off"; else sl_s="installed"; fi
        printf '  %s  %s  [%s]\n' "$sl_n" "$(name_of "$sl_n")" "$sl_s"
        sl_i=$(about "$sl_n" INFO)
        [ -n "$sl_i" ] && printf '      %s\n' "$sl_i"
        sl_d=$(folder_of "$sl_n")
        if [ -z "$sl_d" ] || [ ! -f "${sl_d}uninstall.sh" ]; then
            printf '      not part of this version any more: its own undo removes it\n'
        fi
    done
    echo
}
choose() {     # asks for the numbers -> SEL (in the order of the list); 1 = nothing chosen
    while :; do
        ask 'Remove which? Numbers with spaces (like: 2 5), "all", or just Enter to quit: ' || return 1
        [ -n "$ANSWER" ] || return 1
        ch_sel=""; ch_bad=""
        # everything that is not a letter or a digit separates the numbers (so no * reaches the shell)
        for ch_t in $(printf '%s\n' "$ANSWER" | sed 's/[^A-Za-z0-9]/ /g'); do
            case "$ch_t" in
                all|ALL|All) ch_sel=$ALL; continue ;;
                [0-9]) ch_t=0$ch_t ;;
            esac
            if has "$ch_t" "$ALL"; then
                has "$ch_t" "$ch_sel" || ch_sel="$ch_sel $ch_t"
            else
                ch_bad="$ch_bad $ch_t"
            fi
        done
        if [ -n "$ch_bad" ]; then
            say "not a number of the list above:$ch_bad"
            continue
        fi
        SEL=$(for ch_n in $ALL; do if has "$ch_n" "$ch_sel"; then printf '%s ' "$ch_n"; fi; done)
        [ -n "$SEL" ] && return 0
    done
}

# the features NN-... that this copy has no folder for: undone with what they brought along, each by itself.
# One that cannot be undone stays, marked DISABLED: the boot hook tries again at every start.
remove_gone() {
    rg_rc=0
    [ -n "$R" ] || mount -o remount,rw / 2>/dev/null
    for rg_d in "$BASE/features/$1"-*/; do
        [ -d "$rg_d" ] || continue
        rg_n=$(basename "$rg_d")
        if [ -f "${rg_d}feature-apply.sh" ] && touch "${rg_d}DISABLED" && sh "${rg_d}feature-apply.sh" &&
           rm -rf "${BASE:?}/features/${rg_n:?}" && [ ! -e "$BASE/features/$rg_n" ]; then
            say "$rg_n removed: it is not part of this version any more"
        else
            say "!! $rg_n could not be undone - see the lines above"; rg_rc=1
        fi
    done
    systemctl daemon-reload 2>/dev/null
    sync
    [ ! -f "$HERE/_framework/uninstall-framework.sh" ] || sh "$HERE/_framework/uninstall-framework.sh" || rg_rc=1
    return $rg_rc
}

# the numbers of the installed features, in order (12-carplay-cover is part of 10: its uninstaller takes it too)
ALL=$(ls "$BASE/features" 2>/dev/null | sed 's/^12-carplay-cover$/10-carplay-cover/' | grep '^[0-9][0-9]-' | cut -c1-2 | sort -u | tr '\n' ' ')

if [ $# -eq 0 ]; then
    if [ -z "$ALL" ]; then
        say "no NAC UNCHAINED feature is installed (nothing in $BASE/features)."
        say "To clean up after a damaged installation name the numbers: sh uninstall-all.sh 01 02 ..."
        exit 0
    fi
    show_list
    choose || { say "nothing chosen - nothing removed"; exit 0; }
    echo
    say "To remove:"
    for n in $SEL; do printf '  %s  %s\n' "$n" "$(name_of "$n")"; done
    ask "[NAC UNCHAINED] Remove these? [y/N] "
    case "$ANSWER" in [yY]*) ;; *) say "nothing removed"; exit 0 ;; esac
    set -- $SEL
else
    # numbers on the command line: no questions. "1" means "01"
    args=""
    for n in "$@"; do
        case "$n" in [0-9]) n=0$n ;; esac
        args="$args $n"
    done
    set -f; set -- $args; set +f
fi

# from here on it writes: a dropped telnet or SSH link must not cut it in the middle. The uninstallers inherit this and
# are told that there was a terminal (_framework/hold.sh).
[ -t 1 ] && export NACU_ON_TTY=1
trap '' HUP
# one writing run at a time, for all the features of this one; the logs of an earlier run go, they would read as this one's
nacu_unlock() { :; }
if [ -f "$HERE/_framework/hold.sh" ]; then . "$HERE/_framework/hold.sh"; nacu_lock; fi
rm -f "${NACU_TMP:-/tmp}"/nacu-*-uninstall.log "${NACU_TMP:-/tmp}/nacu-uninstall-all.log"
rc=0; DONE=""; FAILED=""; CHECKS=""
for n in "$@"; do
    d=$(folder_of "$n")
    if [ -z "$d" ] && [ -n "$(installed_id "$n")" ]; then
        echo
        say "===== removing $(installed_id "$n")"
        if remove_gone "$n"; then DONE="$DONE $n"; else FAILED="$FAILED $n"; rc=1; fi
        continue
    fi
    if [ -z "$d" ]; then
        say "feature $n: not installed, and not part of this version - nothing to remove"; continue
    fi
    if [ ! -f "${d}uninstall.sh" ]; then
        say "feature $n: no uninstall.sh in this copy"; rc=1; continue
    fi
    b=$(basename "$d")
    echo
    say "===== removing $b"
    # no input for the uninstaller: whatever it would ask cannot stop it or eat the answers meant for us
    if sh "${d}uninstall.sh" --no-reboot < /dev/null; then
        DONE="$DONE $n"
        [ -f "${d}check-clean.sh" ] && CHECKS="$CHECKS $b/check-clean.sh"
    else
        say "!! $b failed"; FAILED="$FAILED $n"; rc=1
    fi
done
echo
[ -n "$DONE" ] && say "removed:$DONE"
[ -n "$FAILED" ] && say "!! FAILED:$FAILED - see the lines with !! above; running this again finishes the job"
if [ -n "$CHECKS" ]; then
    say "after the reboot, to see that nothing is left (these only read):"
    for c in $CHECKS; do say "   sh $c"; done
fi
say "done (rc=$rc). A reboot completes the removal."
(echo "removed:$DONE  FAILED:$FAILED  rc=$rc" > "${NACU_TMP:-/tmp}/nacu-uninstall-all.log") 2>/dev/null
nacu_unlock
if [ -n "$R" ] && [ "${NACU_ASK_REBOOT:-0}" != 1 ]; then exit $rc; fi
[ -n "$DONE" ] || exit $rc          # nothing was removed: no reboot to offer
ask "[NAC UNCHAINED] Reboot the NAC now? [y/N] "
# over telnet the answer may arrive as "y" + carriage return: anything that starts with y counts
case "$ANSWER" in [yY]*) sync
    # a session over SSH has no address of the system bus, and the NAC's reboot needs it
    DBUS_SYSTEM_BUS_ADDRESS=${DBUS_SYSTEM_BUS_ADDRESS:-unix:path=/run/dbus/system_bus_socket} reboot ||
        say "!! the NAC did not take the reboot - switch it off and on" ;;
esac
exit $rc
