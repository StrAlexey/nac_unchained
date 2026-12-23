#!/bin/sh
# ============================================================================
# NAC UNCHAINED - 04 Cluster navigation from the phone - feature-apply.sh
# (version 8, 23.12:
# the navigation libraries of NAC 44.07.05.22 and 44.02.16.52 are known too;
# version 7, 22.12: our files in /etc whole or not at all on a full disk, a
# config edited on Windows;
# version 6, 18.12: the navigation libraries of NAC 44.06.44.22 are known too -
# libnacu04nomap.so 2 knows their signal numbers;
# version 5, 22.11: switching off on a NAC without the framework - an
# uninstall when nothing is installed - is no failure any more;
# version 4, 21.11: the frame tap goes into the Android Auto service through
# the shared LD_PRELOAD list of the framework instead of a drop-in of its own -
# so that it adds up with feature 02; version 3: + no "Area not mapped" over
# our map; version 2: failures reported, the state of the running parts)
# Idempotent. Run by install.sh and at every boot by nac-unchained.service.
#     sh feature-apply.sh            apply / undo
#     sh feature-apply.sh --status   only report, change nothing
#  - normal:   makes sure our own files in /etc are there and identical to
#              the copies in this folder:
#                preload/oip-pi-androidauto.service (in this folder): our part
#                  of the shared LD_PRELOAD list - the Android Auto service
#                  loads the frame tap (libnacu04aa.so). The framework's
#                  preload-sync.sh writes the one drop-in with every feature's
#                  part (oip-pi-androidauto.service.d/zz-nacu-preload.conf)
#                /etc/systemd/system/nacu-clusternav.service
#                  + its link in multi-user.target.wants
#                /etc/systemd/system/navapp.service.d/nacu04-nomap.conf
#                  our own drop-in next to the stock ones: the NAC navigation
#                  loads libnacu04nomap.so (no "Area not mapped" on the cluster
#                  while our map is there). Only with HIDE_UNMAPPED=1 in the
#                  config and only when the two navigation libraries are the
#                  known ones (md5 pairs, NAC 44.07.33.32, 44.07.05.22, 44.06.44.22 or 44.02.16.52);
#                  otherwise it is removed
#                  and the navigation stays stock.
#  - DISABLED: a file named DISABLED in this folder -> stops the program and
#              removes those files and our part (a folder only if this feature
#              made it and it is empty).
#  - both:     the drop-in of the older versions (nacu04-frametap.conf) is
#              removed if it is still there (an update without uninstalling).
# Independence: no stock or other feature's file is changed; only files with
# our own names are added and removed; the shared drop-in is written only by
# the framework, from the parts of all features. The frame tap reaches the Android Auto
# service - and the hook the navigation - when that service starts: a reboot.
# Exit code: 0 when everything
# asked for is done, 1 otherwise (the lines with !! say what).
# NACU_ROOT is only for tests on a PC (empty on the NAC).
# ============================================================================
R=${NACU_ROOT:-}
ID=04-cluster-nav
D=$R/opt/nac-unchained/features/$ID
SYSD=$R/etc/systemd/system
DROPDIR=$SYSD/oip-pi-androidauto.service.d
DROP=$DROPDIR/nacu04-frametap.conf       # the drop-in of versions 1-3 (now: our part of the shared list)
PART=$D/preload/oip-pi-androidauto.service
TAPLIB=/opt/nac-unchained/features/$ID/libnacu04aa.so   # as the Android Auto service sees it
SYNC=$R/opt/nac-unchained/preload-sync.sh
SHARED=$DROPDIR/zz-nacu-preload.conf
UNIT=nacu-clusternav.service
UNIT_DST=$SYSD/$UNIT
WANTSDIR=$SYSD/multi-user.target.wants
UNIT_WANTS=$WANTSDIR/$UNIT
MADE_DIR=$D/made-dropin-dir        # versions 1-3 made the drop-in folder (it was not there)
MADE_WANTS=$D/made-wants-dir       # ... and multi-user.target.wants (the stock NAC has it)
NAVDROPDIR=$SYSD/navapp.service.d
NAVDROP=$NAVDROPDIR/nacu04-nomap.conf
MADE_NAVDIR=$D/made-navdropin-dir  # ... and navapp.service.d (the stock NAC has it)
NAV_AFW=$R/usr/lib/ovip/AppFwk/Domains/libAfwNavExport.so.1.0.0
NAV_LOGIC=$R/usr/lib/ovip/Nav/libNavigationAppLogicLib.so.1.0.0
# the pairs "libAfwNavExport:libNavigationAppLogicLib" the hook was made for: NAC 44.07.33.32 (made and
# tested there), 44.06.44.22 (other numbers of the signals - libnacu04nomap.so 2 has both - the same code),
# 44.07.05.22 (the numbers of 44.07.33.32) and 44.02.16.52 (those of 44.06.44.22)
NAV_MD5S="17660b0deb6e9508039bb94ce841ec92:466f047bce460465b91eb0a34a732bd7 05126425ceeee826524617b7554b2f73:e940611bc8a16904625422ebfbdbeb7f eca231ee98f55775a4e8aa3ad0a3449a:6e433de012e5cd72d688daf6f9015017 3bdc604a68f645c76fc54886d1dc96f3:c55156cc78c247c71dc22fb9ab1939a2"
NAV_OK=$D/nomap-verified           # "ls -l" of the two libraries when their md5 was right
FLAG=$R/tmp/nacu04-nomap
changed=0; FAILS=0

say() { echo "$ID: $*"; }
fail() { echo "$ID: !! $*"; FAILS=$((FAILS + 1)); }
rw() { [ "$changed" = 1 ] || mount -o remount,rw / 2>/dev/null; changed=1; }
present() { if [ -e "$1" ] || [ -L "$1" ]; then echo present; else echo absent; fi; }
put() {   # put <source> <target> <mode>: whole or not at all - a new file next to it, compared, then swapped in
    cmp -s "$1" "$2" 2>/dev/null && return 0
    rw; pu_n=$2.nacu04-new
    if cp "$1" "$pu_n" 2>/dev/null && cmp -s "$1" "$pu_n" && chmod "$3" "$pu_n" && mv -f "$pu_n" "$2"; then say "installed $2"
    else rm -f "$pu_n"; fail "cannot install $2"; fi
}
nav_known() {  # are the navigation libraries the ones the hook was made for?
    [ -f "$NAV_AFW" ] && [ -f "$NAV_LOGIC" ] || return 1
    sig=$(ls -l "$NAV_AFW" "$NAV_LOGIC" 2>/dev/null)
    # checked before and neither size nor time changed since: no md5 of 13 MB at every boot
    [ -f "$NAV_OK" ] && [ "$(cat "$NAV_OK" 2>/dev/null)" = "$sig" ] && return 0
    case " $NAV_MD5S " in
        *" $(md5sum "$NAV_AFW" 2>/dev/null | cut -c1-32):$(md5sum "$NAV_LOGIC" 2>/dev/null | cut -c1-32) "*) ;;
        *) return 1 ;;
    esac
    echo "$sig" > "$NAV_OK" 2>/dev/null
    return 0
}
nomap_off() {  # our drop-in for the navigation away, and the flag (without it the hook changes nothing)
    if [ -e "$NAVDROP" ] || [ -L "$NAVDROP" ]; then
        rw; rm -f "$NAVDROP"
        if [ -e "$NAVDROP" ] || [ -L "$NAVDROP" ]; then fail "cannot remove $NAVDROP"
        else say "removed $NAVDROP (the navigation is stock again after a reboot)"; fi
    fi
    drop_dir "$NAVDROPDIR" "$MADE_NAVDIR"
    rm -f "$FLAG"
}
legacy_off() { # the drop-in of versions 1-3 away (our part of the shared list replaces it)
    if [ -e "$DROP" ] || [ -L "$DROP" ]; then
        rw; rm -f "$DROP"
        if [ -e "$DROP" ] || [ -L "$DROP" ]; then fail "cannot remove $DROP (the drop-in of an older version)"
        else say "removed $DROP (the drop-in of an older version; the shared list takes over)"; fi
    fi
}
part_on() {    # our part of the shared LD_PRELOAD list of the Android Auto service
    [ -f "$PART" ] && [ "$(cat "$PART")" = "$TAPLIB" ] && return 0
    if mkdir -p "$D/preload" && echo "$TAPLIB" > "$PART"; then say "our part of the shared LD_PRELOAD list: $PART"
    else fail "cannot write $PART"; fi
}
part_off() {
    [ -e "$PART" ] || { rmdir "$D/preload" 2>/dev/null; return 0; }
    rm -f "$PART"
    if [ -e "$PART" ]; then fail "cannot remove $PART"; else say "our part of the shared LD_PRELOAD list removed"; fi
    rmdir "$D/preload" 2>/dev/null
}
sync_list() {  # the framework writes the shared drop-in from the parts of all features
    if [ -f "$SYNC" ]; then
        sh "$SYNC" || fail "the shared LD_PRELOAD list could not be written (the lines with !! above)"
    elif [ -e "$D/DISABLED" ] && ! grep -qF "$TAPLIB" "$SHARED" 2>/dev/null; then
        :   # switching off with no framework there (an uninstall when nothing is installed): no list names our library
    else
        fail "the framework's $SYNC is missing - run install.sh of this feature again"
    fi
}
drop_dir() {   # drop_dir <folder> <marker>: only a folder this feature made, and only when empty
    [ -e "$2" ] || return 0
    if [ ! -d "$1" ]; then
        rm -f "$2"
    elif [ -z "$(ls -A "$1" 2>/dev/null)" ]; then
        rw
        if rmdir "$1"; then rm -f "$2"; say "DISABLED - removed $1 (made by this feature, now empty)"
        else fail "cannot remove $1 (made by this feature, now empty)"; fi
    fi
}

if [ "$1" = "--status" ]; then
    # the settings the map program gets at its next start (clusternav-run.sh reads the same file)
    ZOOM=0.71; EDGE=clamp; KEEP_VIDEO=1; ONLY_OFF_SCREEN=1; HIDE_UNMAPPED=1; EXTRA=""
    [ -r "$D/config" ] && eval "$(tr -d '\r' < "$D/config")"     # it may have been edited on Windows
    say "state: $([ -e "$D/DISABLED" ] && echo "DISABLED (switched off)" || echo "on")"
    say "  config: ZOOM=$ZOOM EDGE=$EDGE KEEP_VIDEO=$KEEP_VIDEO ONLY_OFF_SCREEN=$ONLY_OFF_SCREEN HIDE_UNMAPPED=$HIDE_UNMAPPED EXTRA=\"$EXTRA\" ($D/config)"
    if [ -f "$SHARED" ] && grep -qF "$TAPLIB" "$SHARED"; then sh_t="in it"; else sh_t="NOT in it"; fi
    say "  frame tap: our part $PART: $(present "$PART"); the shared drop-in $SHARED: $(present "$SHARED"), our library $sh_t"
    [ -e "$DROP" ] && say "  !! the drop-in of an older version is still there: $DROP (sh $D/feature-apply.sh removes it)"
    say "  map program unit    $UNIT_DST: $(present "$UNIT_DST"), enabled: $(present "$UNIT_WANTS")"
    say "  program files       $(present "$D/nacu-clusternav") / $(present "$D/libnacu04aa.so") / $(present "$D/libnacu04nomap.so")"
    if [ "$HIDE_UNMAPPED" = 1 ] || [ -e "$NAVDROP" ]; then
        say "  navigation hook drop-in (no \"Area not mapped\" over our map)  $NAVDROP: $(present "$NAVDROP")"
    else
        say "  navigation hook: switched off in the config (HIDE_UNMAPPED=$HIDE_UNMAPPED), its drop-in is not there"
    fi
    if [ -z "$R" ]; then
        p=$(pidof conn_AndroidAutoProjection.out 2>/dev/null | cut -d' ' -f1)
        if [ -z "$p" ]; then t="the Android Auto service does not run"
        elif grep -q libnacu04aa "/proc/$p/maps" 2>/dev/null; then t="loaded in the Android Auto service"
        else t="NOT loaded in the Android Auto service (it gets it when the service starts - reboot)"; fi
        say "  running now: map program $(pidof nacu-clusternav >/dev/null 2>&1 && echo running || echo "not running"); frame tap $t;" \
            "frame file /tmp/nacu04-aa-frame $(present /tmp/nacu04-aa-frame)"
        n=$(pidof NavigationApp 2>/dev/null | cut -d' ' -f1)
        if [ -z "$n" ]; then h="the navigation does not run"
        elif grep -q libnacu04nomap "/proc/$n/maps" 2>/dev/null; then h="loaded in the navigation"
        else h="NOT loaded in the navigation (it gets it when the navigation starts - reboot)"; fi
        say "  running now: navigation hook $h; flag $FLAG: $(cat "$FLAG" 2>/dev/null || echo "none (our map is not on the cluster)")"
        m=$(pidof nacu-clusternav 2>/dev/null | cut -d' ' -f1)
        if [ -n "$m" ]; then
            args=$(tr '\0' ' ' < "/proc/$m/cmdline" 2>/dev/null | sed 's#^[^ ]* ##; s# *$##')
            say "  the map program runs with: $args"
            rz=$(echo " $args " | sed -n 's#.* --zoom \([^ ]*\) .*#\1#p')
            re=$(echo " $args " | sed -n 's#.* --edge \([^ ]*\) .*#\1#p')
            if [ -n "$rz$re" ] && { [ "$rz" != "$ZOOM" ] || [ "$re" != "$EDGE" ]; }; then
                say "  !! the config was changed after the program started - to apply: systemctl restart $UNIT"
            fi
        fi
    fi
    exit 0
fi

if [ -e "$D/DISABLED" ]; then
    if [ -e "$UNIT_DST" ] || [ -L "$UNIT_WANTS" ] || [ -e "$UNIT_WANTS" ]; then
        systemctl stop "$UNIT" 2>/dev/null          # the cluster goes back to the NAC map now
    fi
    for f in "$UNIT_WANTS" "$UNIT_DST"; do
        [ -e "$f" ] || [ -L "$f" ] || continue
        rw; rm -f "$f"
        if [ -e "$f" ] || [ -L "$f" ]; then fail "cannot remove $f"; else say "DISABLED - removed $f"; fi
    done
    part_off
    legacy_off
    sync_list
    drop_dir "$DROPDIR" "$MADE_DIR"
    drop_dir "$WANTSDIR" "$MADE_WANTS"
    nomap_off
else
    if [ -f "$D/libnacu04aa.so" ]; then part_on; else fail "$D/libnacu04aa.so is missing - run install.sh again"; fi
    legacy_off
    sync_list
    put "$D/$UNIT" "$UNIT_DST" 644
    if [ ! -L "$UNIT_WANTS" ] && [ ! -e "$UNIT_WANTS" ]; then
        rw
        [ -d "$WANTSDIR" ] || { touch "$MADE_WANTS" && mkdir -p "$WANTSDIR"; } || rm -f "$MADE_WANTS"   # (the mark first: the undo must know it is ours)
        if ln -s "../$UNIT" "$UNIT_WANTS" 2>/dev/null; then say "enabled $UNIT"
        else fail "cannot enable $UNIT ($UNIT_WANTS)"; fi
    fi
    # ---- no "Area not mapped" on the cluster while our map is there ----
    HIDE_UNMAPPED=1
    [ -r "$D/config" ] && eval "$(tr -d '\r' < "$D/config")"
    if [ "$HIDE_UNMAPPED" = 1 ] && [ -f "$D/libnacu04nomap.so" ] && [ -f "$D/nacu04-nomap.conf" ]; then
        if nav_known; then
            if [ ! -d "$NAVDROPDIR" ]; then
                rw; touch "$MADE_NAVDIR" && mkdir -p "$NAVDROPDIR" || { rm -f "$MADE_NAVDIR"; fail "cannot make $NAVDROPDIR"; }
            fi
            [ -d "$NAVDROPDIR" ] && put "$D/nacu04-nomap.conf" "$NAVDROP" 644
        else
            nomap_off
            fail "the navigation libraries are not known ones (NAC 44.07.33.32, 44.07.05.22, 44.06.44.22 or 44.02.16.52) - \"Area not mapped\" stays as stock (HIDE_UNMAPPED=0 in the config ends this message)"
        fi
    else
        nomap_off
    fi
fi

if [ "$changed" = 1 ]; then
    sync
    systemctl daemon-reload 2>/dev/null
fi
[ "$FAILS" = 0 ]
