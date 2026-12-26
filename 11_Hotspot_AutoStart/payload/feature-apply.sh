#!/bin/sh
# ============================================================================
# NAC UNCHAINED - 11 Hotspot at the start - feature-apply.sh (version 2, 26.12: number 11, it was 12)
# Idempotent. Run by install.sh and at every boot by nac-unchained.service.
#     sh feature-apply.sh            apply / undo
#     sh feature-apply.sh --status   only report, change nothing
#  - normal: our unit /etc/systemd/system/nacu-hotspot.service and its link in
#    multi-user.target.wants are there. It runs hotspot-run.sh once with every
#    start of the NAC;
#  - DISABLED: a file named DISABLED in this folder -> both are removed.
# No stock file is changed and no setting of the NAC is written.
# Exit code: 0 when everything asked for is done, 1 otherwise (the lines with !!).
# NACU_ROOT is only for tests on a PC (empty on the NAC).
# ============================================================================
R=${NACU_ROOT:-}
ID=11-hotspot-autostart
D=$R/opt/nac-unchained/features/$ID
UNIT=nacu-hotspot.service
DST=$R/etc/systemd/system/$UNIT
WANTS=$R/etc/systemd/system/multi-user.target.wants/$UNIT
changed=0; FAILS=0
say()  { echo "$ID: $*"; }
fail() { echo "$ID: !! $*"; FAILS=$((FAILS + 1)); }
rw()   { [ "$changed" = 1 ] || mount -o remount,rw / 2>/dev/null; changed=1; }
there() { [ -e "$1" ] || [ -L "$1" ]; }
OFF=0; [ -e "$D/DISABLED" ] && OFF=1

if [ "$1" = "--status" ]; then
    say "state: $([ "$OFF" = 1 ] && echo "DISABLED (switched off)" || echo on)"
    say "  unit $DST: $(there "$DST" && echo present || echo absent), enabled: $(there "$WANTS" && echo yes || echo no)"
    if [ -z "$R" ]; then
        l11=$(tail -n 1 /tmp/nacu11-hotspot.log 2>/dev/null)
        say "  since this start of the NAC: ${l11:-it has not run}"
    fi
    exit 0
fi

if [ "$OFF" = 1 ]; then
    for f in "$WANTS" "$DST"; do
        there "$f" || continue
        rw; rm -f "$f"
        if there "$f"; then fail "cannot remove $f"; else say "removed $f"; fi
    done
elif [ ! -f "$D/hotspot-run.sh" ] || [ ! -f "$D/$UNIT" ]; then
    fail "hotspot-run.sh or $UNIT is missing in $D - run install.sh again"
else
    if ! cmp -s "$D/$UNIT" "$DST"; then      # whole or not at all: a new file next to it, compared, then swapped in
        rw
        if cp "$D/$UNIT" "$DST.nacu11-new" 2>/dev/null && cmp -s "$D/$UNIT" "$DST.nacu11-new" && chmod 644 "$DST.nacu11-new" && mv -f "$DST.nacu11-new" "$DST"
        then say "installed $DST"
        else rm -f "$DST.nacu11-new"; fail "cannot install $DST"; fi
    fi
    if [ -e "$DST" ] && ! there "$WANTS"; then
        rw
        if ln -s "../$UNIT" "$WANTS" 2>/dev/null; then say "enabled $UNIT"; else fail "cannot enable $UNIT ($WANTS)"; fi
    fi
fi
if [ "$changed" = 1 ]; then sync; systemctl daemon-reload 2>/dev/null; fi
[ "$FAILS" = 0 ]
