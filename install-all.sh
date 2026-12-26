#!/bin/sh
# ============================================================================
# NAC UNCHAINED - install several features in one go (version 4, 18.12: which
# firmware the NAC runs is shown and the yes is asked for it; version 3, 13.12:
# a feature's own question is asked here; version 2, 22.11: a dialog)
#     sh install-all.sh            shows every feature in this folder - its name,
#                                  what it does, whether it is installed - and
#                                  asks which to install
#     sh install-all.sh 01 03      installs these (any combination, any order);
#                                  asks only the yes for the firmware
# Before anything is installed the script shows which firmware the NAC runs: the
# name in /etc/os-release and the version recognised by the files
# (_framework/fw-detect.sh), whether the features are tried on a live NAC with
# it, which of the chosen ones are made for it (FIRMWARE= in about.txt) - and
# asks: Install these on firmware ...? [y/N]. Nothing is installed without y.
# The version that got the yes goes to every installer in NACU_FW_OK: an
# installer does not ask again, but installs nothing when the NAC's files say
# another version.
# Each feature is installed by its own install.sh, exactly as when it is run
# alone (features do not depend on each other). The installers are told not to
# ask for a reboot and get no input at all, so none of them can stop the next
# one; ONE reboot question comes at the end, after all of them.
# What a feature is called and does is in the file about.txt of its folder:
#     NAME=its name   INFO=one line   ALT=NN (a feature it is never installed
#     together with - an alternative, like 04 and 06)
# A feature may have ONE question of its own there (06: which instrument
# cluster the car has):
#     ASK=the question   ASK_ANSWERS=the answers it takes, words (like: 1 2)
#     ASK_<answer>=what that answer means   ASK_ENTER=what just Enter means
# It is asked here, before the first installer runs - also with numbers on the
# command line - and the answer goes to that feature's installer in the
# environment variable NACU_FEATURE_ANSWER (empty: just Enter or no input - the
# installer then does as when it is run alone without an answer).
# In the dialog: of two alternatives picked together the script asks which one;
# one whose alternative is installed is left out (remove the other first).
# With numbers on the command line two alternatives together are refused
# before anything is installed.
# Exit code: 0 when every installer that ran succeeded (also when nothing was
# chosen), 1 otherwise.
# NACU_ROOT is only for tests on a PC (empty on the NAC); there the reboot
# question is asked only with NACU_ASK_REBOOT=1, the features' own questions
# only with NACU_ASK_FEATURES=1 and the yes for the firmware with numbers on the
# command line only with NACU_ASK_FW=1.
# ============================================================================
HERE=$(cd "$(dirname "$0")" && pwd)
R=${NACU_ROOT:-}
BASE=$R/opt/nac-unchained
say() { echo "[NAC UNCHAINED] $*"; }
[ -n "$R" ] || [ "$(id -u)" = 0 ] || { echo "run as root" >&2; exit 1; }
[ -f "$HERE/_framework/fw-detect.sh" ] ||
    { echo "[NAC UNCHAINED] ERROR: _framework/fw-detect.sh not found - copy the whole NAC_UNCHAINED folder" >&2; exit 1; }
. "$HERE/_framework/fw-detect.sh"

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
name_of() {    # NN -> the feature's name (from the folder's name when about.txt has none)
    nm_v=$(about "$1" NAME)
    [ -n "$nm_v" ] || nm_v=$(basename "$(folder_of "$1")" | cut -c4- | tr '_' ' ')
    echo "$nm_v"
}
# NN -> NN-name when installed. 12-hotspot-autostart is feature 11 now; not counted: 12-carplay-cover (part of 10 now),
# 11-carplay-drag (part of 05) and 11-carplay-60fps (no longer in this fork)
installed_id() {
    in_p="$1-"; [ "$1" != 11 ] || in_p='1[12]-hotspot-autostart$'
    ls "$BASE/features" 2>/dev/null | grep "^$in_p" | grep -v '^12-carplay-cover$' | head -n 1
}
state_of() {   # NN -> nothing, "installed" or "installed, switched off"
    st_id=$(installed_id "$1")
    [ -n "$st_id" ] || return 0
    if [ -e "$BASE/features/$st_id/DISABLED" ]; then echo "installed, switched off"; else echo "installed"; fi
}
alt_of() {     # NN -> the number of its alternative in this folder (nothing when it has none)
    al_v=$(about "$1" ALT)
    if [ -z "$al_v" ]; then
        for al_m in $ALL; do
            if [ "$(about "$al_m" ALT)" = "$1" ]; then al_v=$al_m; break; fi
        done
    fi
    if has "$al_v" "$ALL" && [ "$al_v" != "$1" ]; then echo "$al_v"; fi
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
drop() {       # WORD LIST -> LIST without WORD
    for dr_w in $2; do [ "$dr_w" = "$1" ] || printf '%s ' "$dr_w"; done
}
answer_of() {  # NN -> the answer given to that feature's own question (nothing when there was none)
    for ao_w in $ANSWERS; do
        case "$ao_w" in "$1="*) echo "${ao_w#*=}"; return 0 ;; esac
    done
    return 0
}
questions() {  # NN... -> ANSWERS (words "NN=answer"): the own question of each of these features that has one
    for qs_n in "$@"; do
        qs_q=$(about "$qs_n" ASK)
        qs_a=$(about "$qs_n" ASK_ANSWERS | sed 's/[^A-Za-z0-9 ]//g')
        [ -n "$qs_q" ] && [ -n "$(echo $qs_a)" ] || continue
        qs_x=$(alt_of "$qs_n")
        if [ -n "$qs_x" ] && [ -n "$(installed_id "$qs_x")" ]; then continue; fi    # its installer will refuse (the alternative is installed): nothing to ask
        echo
        say "$qs_n ($(name_of "$qs_n")) asks: $qs_q"
        for qs_w in $qs_a; do
            qs_t=$(about "$qs_n" "ASK_$qs_w")
            if [ -n "$qs_t" ]; then printf '  %s = %s\n' "$qs_w" "$qs_t"; else printf '  %s\n' "$qs_w"; fi
        done
        qs_t=$(about "$qs_n" ASK_ENTER)
        printf '  just Enter = %s\n' "${qs_t:-no answer}"
        while :; do
            ask "Your answer ($(echo $qs_a | sed 's/ /, /g'), or just Enter): " || break
            qs_v=$(printf '%s\n' "$ANSWER" | sed 's/ //g')
            [ -n "$qs_v" ] || break
            if has "$qs_v" "$qs_a"; then ANSWERS="$ANSWERS $qs_n=$qs_v"; break; fi
            say "not one of the answers: $qs_v"
        done
    done
}

show_list() {
    echo
    say "The features in this folder:"
    echo
    for sl_n in $ALL; do
        sl_s=$(state_of "$sl_n"); sl_a=$(alt_of "$sl_n")
        if [ -n "$sl_s" ]; then printf '  %s  %s  [%s]\n' "$sl_n" "$(name_of "$sl_n")" "$sl_s"
        else printf '  %s  %s\n' "$sl_n" "$(name_of "$sl_n")"; fi
        sl_i=$(about "$sl_n" INFO)
        [ -n "$sl_i" ] && printf '      %s\n' "$sl_i"
        if [ -n "$sl_a" ]; then
            if [ -z "$sl_s" ] && [ -n "$(installed_id "$sl_a")" ]; then
                printf '      an alternative to %s, which is installed: to switch, remove %s first\n' "$sl_a" "$sl_a"
            else
                printf '      an alternative to %s: the two are never installed together\n' "$sl_a"
            fi
        fi
    done
    echo
}
choose() {     # asks for the numbers -> SEL (in the order of the list); 1 = nothing chosen
    while :; do
        ask 'Install which? Numbers with spaces (like: 2 5), "all", or just Enter to quit: ' || return 1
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
            say "not a feature number of the list above:$ch_bad"
            continue
        fi
        SEL=$(for ch_n in $ALL; do if has "$ch_n" "$ch_sel"; then printf '%s ' "$ch_n"; fi; done)
        [ -n "$SEL" ] && return 0
    done
}
resolve() {    # takes out of SEL what cannot be installed now; 1 = no answer to a question
    for rs_n in $SEL; do
        has "$rs_n" "$SEL" || continue
        rs_a=$(alt_of "$rs_n")
        [ -n "$rs_a" ] || continue
        rs_ni=$(installed_id "$rs_n"); rs_ai=$(installed_id "$rs_a")
        if [ -n "$rs_ai" ]; then
            if [ -z "$rs_ni" ]; then
                say "$rs_n ($(name_of "$rs_n")) is left out: its alternative $rs_a ($(name_of "$rs_a")) is installed."
                say "   To switch to $rs_n, remove $rs_a first: sh uninstall-all.sh"
                SEL=$(drop "$rs_n" "$SEL")
            fi
        elif [ -z "$rs_ni" ] && has "$rs_a" "$SEL"; then
            # neither is installed and both were picked (when this one is installed, the other is left out at its turn)
            say "$rs_n ($(name_of "$rs_n")) and $rs_a ($(name_of "$rs_a")) are alternatives: only one of them is installed."
            while :; do
                ask "Which of the two? Type $rs_n or $rs_a (just Enter to quit): " || return 1
                [ -n "$ANSWER" ] || return 1
                case "$ANSWER" in [0-9]) ANSWER=0$ANSWER ;; esac
                if [ "$ANSWER" = "$rs_n" ]; then SEL=$(drop "$rs_a" "$SEL"); break; fi
                if [ "$ANSWER" = "$rs_a" ]; then SEL=$(drop "$rs_n" "$SEL"); break; fi
            done
        fi
    done
    return 0
}

# the numbers of the feature folders here that have an installer, in order
ALL=$(for d in "$HERE"/[0-9][0-9]_*/; do [ -f "${d}install.sh" ] && basename "$d" | cut -c1-2; done | sort -u | tr '\n' ' ')

if [ $# -eq 0 ]; then
    [ -n "$ALL" ] || { say "no feature folder with an install.sh next to this script"; exit 1; }
    show_list
    choose || { say "nothing chosen - nothing installed"; exit 0; }
    resolve || { say "no answer - nothing installed"; exit 0; }
    [ -n "$SEL" ] || { say "nothing left to install"; exit 0; }
    echo
    say "To install:"
    for n in $SEL; do printf '  %s  %s\n' "$n" "$(name_of "$n")"; done
    echo
    fw_detect
    fw_show
    fw_made "$HERE" $SEL
    ask "[NAC UNCHAINED] Install these on $(fw_text)? [y/N] "
    case "$ANSWER" in [yY]*) ;; *) say "nothing installed"; exit 0 ;; esac
    set -- $SEL
else
    # numbers on the command line: no questions but the yes for the firmware. "1" means "01";
    # two alternatives together are refused
    args=""
    for n in "$@"; do
        case "$n" in [0-9]) n=0$n ;; esac
        args="$args $n"
    done
    set -f; set -- $args; set +f
    for n in "$@"; do
        has "$n" "$ALL" || continue
        a=$(alt_of "$n")
        if has "$a" "$*"; then
            say "!! $n ($(name_of "$n")) and $a ($(name_of "$a")) are alternatives: they are never installed together."
            say "!! Nothing installed - name only one of the two."
            exit 1
        fi
    done
    fw_confirm "$*" "$HERE" $(for n in "$@"; do has "$n" "$ALL" && printf '%s ' "$n"; done)
    case $? in
        0) ;;
        1) exit 0 ;;        # no: nothing installed, as in the dialog
        *) exit 1 ;;
    esac
fi
# the version that got the yes: the installers check it against the NAC's files and do not ask again
NACU_FW_OK=$FW_VERSION
export NACU_FW_OK

# the features' own questions: all of them before the first installer runs
ANSWERS=""
if [ -z "$R" ] || [ "${NACU_ASK_FEATURES:-0}" = 1 ]; then questions "$@"; fi

# from here on it writes: a dropped telnet or SSH link must not cut it in the middle. The installers inherit this and
# are told that there was a terminal (_framework/hold.sh).
[ -t 1 ] && export NACU_ON_TTY=1
trap '' HUP
# one writing run at a time, for all the features of this one; the logs of an earlier run go, they would read as this one's
nacu_unlock() { :; }
if [ -f "$HERE/_framework/hold.sh" ]; then . "$HERE/_framework/hold.sh"; nacu_lock; fi
rm -f "${NACU_TMP:-/tmp}"/nacu-*-install.log "${NACU_TMP:-/tmp}/nacu-install-all.log"
rc=0; DONE=""; FAILED=""
for n in "$@"; do
    d=$(folder_of "$n")
    if [ -z "$d" ] || [ ! -f "${d}install.sh" ]; then
        say "feature $n: nothing to install"; rc=1; continue
    fi
    b=$(basename "$d")
    echo
    say "===== installing $b"
    # no input for the installer: whatever it would ask cannot stop it or eat the answers meant for us
    # (the answer to its own question, if it has one and got one above, is in NACU_FEATURE_ANSWER)
    if NACU_FEATURE_ANSWER=$(answer_of "$n") sh "${d}install.sh" --no-reboot < /dev/null; then
        DONE="$DONE $n"
    else
        say "!! $b failed"; FAILED="$FAILED $n"
    fi
done
# One more try for an installer that failed, after the others: it may have refused because of
# an older version of another feature, and this very run has updated that one meanwhile
# (02 next to a 04 from before 21.11). Installing again is harmless for every feature.
if [ -n "$FAILED" ] && [ -n "$DONE" ]; then
    again=$FAILED; FAILED=""
    for n in $again; do
        d=$(folder_of "$n"); b=$(basename "$d")
        echo
        say "===== trying $b again, now that the others are installed"
        if NACU_FEATURE_ANSWER=$(answer_of "$n") sh "${d}install.sh" --no-reboot < /dev/null; then
            DONE="$DONE $n"
        else
            say "!! $b failed again"; FAILED="$FAILED $n"
        fi
    done
fi
[ -n "$FAILED" ] && rc=1
echo
[ -n "$DONE" ] && say "installed:$DONE"
[ -n "$FAILED" ] && say "!! FAILED:$FAILED - see the lines with !! above"
say "done (rc=$rc). A reboot applies everything."
(echo "installed:$DONE  FAILED:$FAILED  rc=$rc" > "${NACU_TMP:-/tmp}/nacu-install-all.log") 2>/dev/null
nacu_unlock
if [ -n "$R" ] && [ "${NACU_ASK_REBOOT:-0}" != 1 ]; then exit $rc; fi
[ -n "$DONE" ] || exit $rc          # nothing was installed: no reboot to offer
ask "[NAC UNCHAINED] Reboot the NAC now? [y/N] "
# over telnet the answer may arrive as "y" + carriage return: anything that starts with y counts
case "$ANSWER" in [yY]*) sync; reboot ;; esac
exit $rc
