#!/bin/sh
# ============================================================================
# NAC UNCHAINED - 11 Wireless CarPlay track - feature-apply.sh (version 1, 27.12)
# Idempotent. Run by install.sh and at every boot by nac-unchained.service.
#  - TRACK=1 in ./config (the default), on a NAC whose CarPlay receiver and
#    ipod-player are the known ones:
#      preload/oip-pi-dipo.service (in this folder): our part of the shared
#        LD_PRELOAD list of the CarPlay service (libnacu11trk.so);
#        _framework's preload-sync.sh writes the drop-in
#      /etc/systemd/system/nacu-cp-track.service + its link
#  - TRACK=0, another firmware, or a file named DISABLED in this folder:
#      both are taken away
# No stock file is changed. The library gets into the CarPlay service when that
# service starts: a reboot.
#     sh feature-apply.sh --status     only report
# Exit code: 0 when everything asked for is done, 1 otherwise (lines with !!).
# NACU_ROOT is only for tests on a PC (empty on the NAC).
# ============================================================================
R=${NACU_ROOT:-}
ID=11-cp-track
D=$R/opt/nac-unchained/features/$ID
D02=$R/opt/nac-unchained/features/02-wireless-aa
SYSD=$R/etc/systemd/system
PART=$D/preload/oip-pi-dipo.service
LIB=/opt/nac-unchained/features/$ID/libnacu11trk.so     # as the CarPlay service sees it
SYNC=$R/opt/nac-unchained/preload-sync.sh
UNIT=nacu-cp-track.service
UNIT_DST=$SYSD/$UNIT
WANTSDIR=$SYSD/multi-user.target.wants
UNIT_WANTS=$WANTSDIR/$UNIT
TRACK=1; COVER=1
changed=0; FAILS=0

say() { echo "$ID: $*"; }
fail() { echo "$ID: !! $*"; FAILS=$((FAILS + 1)); }
rw() { [ "$changed" = 1 ] || mount -o remount,rw / 2>/dev/null; changed=1; }
there() { [ -e "$1" ] || [ -L "$1" ]; }
present() { if there "$1"; then echo present; else echo absent; fi; }
known() { sh "$D/track-run.sh" --known; }

[ -r "$D/config" ] && eval "$(tr -d '\r' < "$D/config")"     # it may have been edited on Windows

if [ "$1" = --status ]; then
    if [ -e "$D/DISABLED" ]; then say "DISABLED"
    elif [ "$TRACK" = 0 ]; then say "switched off (TRACK=0)"
    elif ! known; then say "off: the CarPlay receiver or ipod-player of this NAC is not a known one (44.06.44.22)"
    else say "on, cover: $([ "$COVER" = 0 ] && echo off || echo on)"; fi
    say "    part $(present "$PART"); unit $(present "$UNIT_DST"), enabled: $(present "$UNIT_WANTS")"
    lo=0
    for p in $(pidof conn_DigitalIPodOut); do grep -q 'libnacu11trk\.so' "/proc/$p/maps" 2>/dev/null && lo=1; done
    say "    our library in the CarPlay service now: $([ "$lo" = 1 ] && echo yes || echo "no (after a reboot)")"
    { [ -d "$D02" ] && [ ! -e "$D02/DISABLED" ]; } || say "    note: 02 is not installed - without wireless CarPlay there is nothing to show"
    exit 0
fi

put() {   # put <source> <target> <mode>: whole or not at all - a new file next to it, compared, then swapped in
    cmp -s "$1" "$2" 2>/dev/null && return 0
    rw; pu_n=$2.nacu11-new
    if cp "$1" "$pu_n" 2>/dev/null && cmp -s "$1" "$pu_n" && chmod "$3" "$pu_n" && mv -f "$pu_n" "$2"; then say "installed $2"
    else rm -f "$pu_n"; fail "cannot install $2"; fi
}
gone() {  # gone <path>...
    for go_f in "$@"; do
        there "$go_f" || continue
        rw; rm -f "$go_f"
        if there "$go_f"; then fail "cannot remove $go_f"; else say "removed $go_f"; fi
    done
}
hooks_on() {
    if [ "$(cat "$PART" 2>/dev/null)" != "$LIB" ]; then
        if mkdir -p "$D/preload" && echo "$LIB" > "$PART"; then say "our part of the shared LD_PRELOAD list: $PART"
        else fail "cannot write $PART"; fi
    fi
    put "$D/$UNIT" "$UNIT_DST" 644
    if [ "$(readlink "$UNIT_WANTS" 2>/dev/null)" != "../$UNIT" ]; then
        rw
        if mkdir -p "$WANTSDIR" && ln -sf "../$UNIT" "$UNIT_WANTS"; then say "enabled $UNIT"; else fail "cannot enable $UNIT"; fi
    fi
}
hooks_off() {
    [ -n "$R" ] || ! there "$UNIT_DST" || systemctl stop "$UNIT" 2>/dev/null
    gone "$UNIT_WANTS" "$UNIT_DST"
    if [ -e "$PART" ]; then
        rm -f "$PART"
        if [ -e "$PART" ]; then fail "cannot remove $PART"; else say "our part of the shared LD_PRELOAD list removed"; fi
    fi
    rmdir "$D/preload" 2>/dev/null
}

if [ -e "$D/DISABLED" ] || [ "$TRACK" = 0 ]; then hooks_off
elif known; then hooks_on
else hooks_off; fail "the CarPlay receiver or ipod-player of this NAC is not a known one (44.06.44.22) - the track stays off"; fi

if [ -r "$SYNC" ]; then sh "$SYNC" || fail "the shared LD_PRELOAD list is not as it should be (the lines above)"
else fail "$SYNC is missing - install the feature again"; fi
if [ "$changed" = 1 ]; then sync; systemctl daemon-reload 2>/dev/null; fi
[ "$FAILS" = 0 ]
