#!/bin/sh
# ============================================================================
# NAC UNCHAINED - 09 Themes Menus - feature-apply.sh (version 1.0.4, 16.12: the
# status line for the 4 mounts of 1.0.1 with grep -x -F - BusyBox 1.21.1 of the
# NAC finds nothing with -x alone, so the line said "!! 4 mount(s)"; version 1.0.2, 15.12: the
# status counts the 6 mounts of apply.sh 1.0.2 and names the 4 of an older
# version laid at this boot; version 1.0.1, 07.12: the status in the words of the
# other features - units with their paths, "running now:" instead of the raw
# mount lines (those only when the number is not as expected); version 1, 01.12)
# Idempotent. Run by install.sh / uninstall.sh and at every boot by
# nac-unchained.service.
#     sh feature-apply.sh              our hooks in /etc as they should be
#     sh feature-apply.sh --status     only report, change nothing
#     sh feature-apply.sh --selfcheck  the whole chain in a mount namespace of
#                                      its own (selfcheck.sh); changes nothing
#                                      the interface sees
#  - normal: our two units in /etc/systemd/system, identical to the copies in
#    this folder, each enabled with a link in focussed.target.wants (the stock
#    folder of the interface master; it is never made or removed by us):
#      nacu09-themes.service   lays the theme files over at boot (apply.sh),
#                              before the interface master;
#      nacu09-confirm.service  the boot guard's confirmation (confirm.sh);
#  - DISABLED (a file of that name in this folder): both units and links away.
#    Mounts of this boot stay until the reboot (taking them off now would leave
#    a selected theme 7 or 8 without pictures); sh apply.sh undo takes them off.
# Nothing else of the NAC is changed here: the theme files are laid over at
# boot, for that boot only (apply.sh). No stock or other feature's file is
# touched; only files with our own names are added and removed.
# Exit code: 0 when everything asked for is done, 1 otherwise (lines with !!).
# NACU_ROOT is only for tests on a PC (empty on the NAC).
# ============================================================================
set -f
R=${NACU_ROOT:-}
TMPD=${NACU_TMP:-/tmp}
ID=09-themes-menus
D=$R/opt/nac-unchained/features/$ID
ST=$D/state
SYSD=$R/etc/systemd/system
WANTS=$SYSD/focussed.target.wants
UNITS="nacu09-themes.service nacu09-confirm.service"
changed=0; FAILS=0

say()  { echo "$ID: $*"; }
fail() { echo "$ID: !! $*"; FAILS=$((FAILS + 1)); }
rw()   { [ "$changed" = 1 ] || mount -o remount,rw / 2>/dev/null; changed=1; }
present() { if [ -e "$1" ] || [ -L "$1" ]; then echo present; else echo absent; fi; }
ours() { grep -E 'nacu09|libUniversePlugin_Pixel|SETTINGS_0013SkinLogic|Pixel_hd/assets/images|libHMIMasterLib|libSettingsAppLogic' "$R/proc/mounts" 2>/dev/null; }
put() {      # put <source> <target> <mode>: our unit, written via a new file and mv
    cmp -s "$1" "$2" 2>/dev/null && return 0
    rw
    if cp "$1" "$2.nacu09-new" 2>/dev/null && chmod "$3" "$2.nacu09-new" && mv -f "$2.nacu09-new" "$2"; then
        say "installed $2"
    else
        rm -f "$2.nacu09-new"; fail "cannot install $2"
    fi
}
gone() {     # gone <file>: one of our files in /etc away
    [ -e "$1" ] || [ -L "$1" ] || return 0
    rw; rm -f "$1"
    if [ -e "$1" ] || [ -L "$1" ]; then fail "cannot remove $1"; else say "removed $1"; fi
}

OFF=0; [ -e "$D/DISABLED" ] && OFF=1

if [ "$1" = "--status" ]; then
    if [ "$OFF" = 1 ]; then st="DISABLED (switched off)"
    elif [ -e "$ST/tripped" ]; then st="switched OFF by the boot guard: $(cat "$ST/tripped" 2>/dev/null) [run install.sh to try again]"
    else st=on; fi
    say "state: $st"
    say "  boot guard: unconfirmed boots in a row: $(cat "$ST/pending" 2>/dev/null || echo 0) (switches off at 3)"
    for u in $UNITS; do
        say "  unit $SYSD/$u: $(present "$SYSD/$u"), enabled: $(present "$WANTS/$u")"
    done
    if sh "$D/allthemes.sh" --check 2>/dev/null; then say "  themes in the menu: all 8 (from the next boot, if not yet)"
    else say "  themes in the menu: only those coded in the car (ALL_THEMES in $D/config; firmware 44.06.44.22)"; fi
    m=$(ours)
    c=$(echo "$m" | grep -c .)
    mp=$(echo "$m" | cut -d' ' -f2)      # the mount points
    if [ -z "$m" ]; then
        say "  running now: the stock theme files - nothing of 09 laid over on this boot"
    elif [ "$c" = 6 ]; then
        say "  running now: ACTIVE on this boot - our 6 mounts (theme module, theme menu, Pixel pictures with the stock ones bound inside, the private views in /run/nacu09)"
    elif [ "$c" = 8 ]; then
        say "  running now: ACTIVE on this boot - our 8 mounts (theme module, theme menu, Pixel pictures with the stock ones bound inside, the private views in /run/nacu09, the interface and settings libraries with all 8 themes)"
    elif [ "$c" = 7 ]; then
        say "  running now: ACTIVE on this boot with the 7 mounts of the first version with all themes; from the next boot 8"
    elif [ "$c" = 4 ] && echo "$mp" | grep -q -x -F "$R/run/nacu09/orig-images" && ! echo "$mp" | grep -q -e /run/nacu09/our-images -e /.nacu09-stock; then
        say "  running now: ACTIVE on this boot with the 4 mounts of version 1.0.1 or older; this version lays its 6 from the next boot"
    else
        say "  running now: !! $c mount(s) of ours (6 or 8 when it is active):"
        echo "$m" | sed "s/^/$ID:     /"
    fi
    if [ -z "$R" ] && [ -s "$TMPD/nacu09-pixelwrap.log" ]; then
        say "  running now: wrapper log $TMPD/nacu09-pixelwrap.log: $(grep -c . "$TMPD/nacu09-pixelwrap.log") lines, complaints in it: $(grep -c '!!' "$TMPD/nacu09-pixelwrap.log"), $(grep -c 'loaded and checked' "$TMPD/nacu09-pixelwrap.log") processes loaded the stock module"
    fi
    if [ -s "$ST/boots.log" ]; then
        say "  the last boots ($ST/boots.log):"
        tail -n 6 "$ST/boots.log" | sed "s/^/$ID:     /"
    fi
    exit 0
fi

if [ "$1" = "--selfcheck" ]; then
    [ -d "$D" ] || { say "not installed: the selfcheck runs during the installation (sh 09_Themes_Menus/install.sh)"; exit 1; }
    [ -f "$D/selfcheck.sh" ] || { fail "$D/selfcheck.sh is missing - run install.sh again"; exit 1; }
    sc_before=$(ours)
    unshare -m sh "$D/selfcheck.sh"
    rc=$?
    # whatever happened in there, the system must have exactly the mounts of ours it had
    # before (none, or those of this boot when 09 is active)
    if [ "$(ours)" != "$sc_before" ]; then
        fail "after the selfcheck the system has other mounts of ours than before:"
        ours | sed "s/^/$ID:     /"
        exit 1
    fi
    exit $rc
fi

if [ "$OFF" = 0 ] && [ -f "$D/allthemes.sh" ]; then      # all 8 themes, as ALL_THEMES in the config says now
    sh "$D/allthemes.sh" --check; at_a=$?
    at_o=$(sh "$D/allthemes.sh"); at_rc=$?
    if [ "$at_rc" = 2 ]; then fail "${at_o#*!! }"
    elif { [ "$at_rc" = 0 ] && [ "$at_a" != 0 ]; } || { [ "$at_rc" != 0 ] && [ "$at_a" = 0 ]; }; then echo "$at_o (from the next boot)"; fi
fi
if [ "$OFF" = 0 ]; then
    if [ ! -d "$WANTS" ]; then
        fail "$WANTS is not on this NAC - 09 cannot start before the interface; it stays off"
        for u in $UNITS; do gone "$SYSD/$u"; done
    else
        for u in $UNITS; do
            if [ ! -f "$D/$u" ]; then
                fail "$D/$u is missing - run install.sh again"
                gone "$WANTS/$u"
                gone "$SYSD/$u"
                continue
            fi
            put "$D/$u" "$SYSD/$u" 644
            if [ ! -L "$WANTS/$u" ] && [ ! -e "$WANTS/$u" ]; then
                rw
                if ln -s "../$u" "$WANTS/$u" 2>/dev/null; then say "enabled $u"
                else fail "cannot enable $u ($WANTS/$u)"; fi
            fi
        done
    fi
else
    for u in $UNITS; do
        gone "$WANTS/$u"
        gone "$SYSD/$u"
    done
fi

if [ "$changed" = 1 ]; then
    sync
    systemctl daemon-reload 2>/dev/null
fi
[ "$FAILS" = 0 ]
