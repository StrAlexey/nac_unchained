#!/bin/sh
# ============================================================================
# NAC UNCHAINED - 09 Themes Menus - apply.sh (version 1.0.7, 23.12: every program
# that takes the theme module waits for this script now (nacu09-themes.service), so
# the guard's count goes to the disk alone (fsync), no longer everything the NAC has
# written so far (sync); the log has a time after the checks and after that count,
# and says which processor group we run in. Version 1.0.5, 18.12: the stock
# theme module of firmware 44.06.44.22 is known too - stock.md5 lists one a
# firmware, the module and its copy must both be the one of this NAC; version 1.0.4, 16.12: the picture
# trees an update leaves behind are no longer deleted here, before the mounts - on
# the bench that took 6.7 s at the first boot after an update and a stock program
# started before our mounts; confirm.sh deletes them after the boot is confirmed.
# Version 1.0.3, 16.12: undo also
# takes off a mount whose file an update has replaced. install.sh puts every
# file in as a new file and mv; this kernel then shows the mount made from the
# old file as "<path>\040(deleted)" in /proc/mounts, and undo of 1.0.2 did not
# know it: the selfcheck of an update over a running 09 found the old wrapper
# and menu still laid over and refused. Version 1.0.2, 15.12: the stock
# pictures are bound INSIDE our picture folder. Stock programs that systemd
# starts in a mount namespace of their own before this script
# (DriveApplication, ClimateApplication) lost every stock icon of the theme with
# 1.0.1: there /run/nacu09/orig-images was covered by our own tree, and the links
# of our tree into it went round in a circle - Peugeot 508, RESEARCH 5.219.
# Version 1.0.1, 07.12: only words; version 1, 01.12)
#   sh apply.sh boot        at every boot, run by nacu09-themes.service BEFORE every
#                           program that takes the theme module (the unit is
#                           ordered so)
#   sh apply.sh selfcheck   the same mounts, only for selfcheck.sh in a mount
#                           namespace of its own (no guard, no state written)
#   sh apply.sh undo        takes our mounts off (lazily when a running program
#                           holds them); processes that loaded the wrapper keep it
#                           until they end - a reboot is the full way back
# What it lays over stock files for ONE boot (bind mounts; nothing is written
# into a stock file, and every mount is gone at the next boot):
#  - the theme module /usr/lib/ovip/Universes/libUniversePlugin_Pixel.so <-
#    nacu09-pixelwrap.so: the wrapper loads the copy of the stock module kept in
#    stock/ of this folder and hands everything on, except: slots 3 and 5 swap
#    their descriptions (so the NAC sends 03 to the cluster for DICHROIQUE and 05
#    for RED); slots 7 and 8 get the BLUE description with the folders ambiance_7/
#    and ambiance_8/ and its theme colours recoloured (SAPPHIRE, CASHMERE);
#  - the theme menu SETTINGS_0013SkinLogic.qml <- ours (labels of slots 3, 5, 7, 8);
#  - the Pixel picture folder .../Pixel_hd/assets/images <- images/ of this
#    folder: ambiance_7 and ambiance_8, and for every stock entry a RELATIVE link
#    into .nacu09-stock/ of the same tree, onto which the stock folder is bound.
# Six mounts, in this order:
#    1. the stock folder at /run/nacu09/orig-images, made PRIVATE at once (else
#       our mount over the stock folder would propagate onto it - probe 1);
#    2. images/ of this folder at /run/nacu09/our-images, made PRIVATE at once:
#       our tree is laid over from there, so it is no peer of /opt, and the stock
#       folder bound inside it (6) never shows up under /opt (a rm -rf of this
#       folder would reach the stock pictures there);
#    3. the wrapper, 4. the menu QML, 5. our tree (2) over the stock folder;
#    7. (24.12; only with a good copy in all/, made by allthemes.sh) the interface
#       library libHMIMasterLib.so.1.0.0 <- that copy: the menu shows all 8 themes,
#       not only those coded in the car; 8. with it, and only together, the settings
#       library libSettingsAppLogic.so.1.0.0 <- its copy in all/: the entry shows also
#       when the instrument cluster has fewer themes. Without the copy, or when it does not
#       belong to this NAC's library, 09 goes on with the six others.
#    6. the stock folder (1) onto .nacu09-stock inside our tree (5). It goes
#       wherever our tree goes: into every mount namespace that gets our tree,
#       also one that systemd made for a stock program BEFORE this script.
# Everything or nothing: every stock and own file is checked (MD5) before the first
# mount, and after the mounts every path is checked again; any difference and
# every mount is taken off - the boot goes on stock. Also when systemd stops this
# script (time limit): our mounts are taken off.
# Boot guard (the interface master restarts the whole NAC when it fails once:
# OnFailure=recovery@...:1): state/pending counts the boots that applied 09 and
# were not confirmed by confirm.sh (the interface master alive at 45 s of uptime).
# At GUARD_MAX such boots in a row the feature switches itself off (state/tripped)
# until install.sh runs again; a boot that applied nothing is not counted.
# NACU09_IGNORE_UI=1 (only selfcheck.sh sets it) skips the "interface already
# running" stop - honoured ONLY in a mount namespace other than PID 1's.
# Logs: ${NACU_TMP:-/tmp}/nacu09-apply.log (this boot), state/boots.log (one line
# per boot, the last 30 kept). NACU_ROOT / NACU_TMP are only for tests on a PC.
# ============================================================================
R=${NACU_ROOT:-}
TMPD=${NACU_TMP:-/tmp}
ID=09-themes-menus
D=$R/opt/nac-unchained/features/$ID
ST=$D/state
COPY=$D/stock/libUniversePlugin_Pixel.so
PLUGIN=$R/usr/lib/ovip/Universes/libUniversePlugin_Pixel.so
QML=$R/mnt/mmc_ovip/media/datastore/ui/HMIApplications/Settings/qml/SettingsHMILib/SETTINGS_0013SkinLogic.qml
IMAGES=$R/mnt/mmc_ovip/media/datastore/ui/HMIResources/Universes/Pixel_hd/assets/images
ORIGIMG=$R/run/nacu09/orig-images
OURVIEW=$R/run/nacu09/our-images
OURIMG=$D/images
MASTER=$R/usr/lib/ovip/UIFramework/HMIMasterLib/libHMIMasterLib.so.1.0.0
ALLCOPY=$D/all/libHMIMasterLib.so.1.0.0      # made by allthemes.sh
SETLIB=$R/usr/lib/ovip/Settings/SettingsAppLogicLib/libSettingsAppLogic.so.1.0.0
SETCOPY=$D/all/libSettingsAppLogic.so.1.0.0  # the same
STOCKDIR=.nacu09-stock           # the empty folder in our tree the stock folder is bound onto
INSIDE=$IMAGES/$STOCKDIR
PROBE=FOND_trame_whd.png         # a picture checked in every view (themes09-check.md5)
WRAPLOG=$TMPD/nacu09-pixelwrap.log
GUARD_MAX=3
MODE=${1:-}

case "$MODE" in
    boot) LOG=$TMPD/nacu09-apply.log ;;
    selfcheck) LOG=$TMPD/nacu09-selfcheck.log ;;
    undo) LOG=$TMPD/nacu09-apply.log ;;
    *) echo "usage: sh apply.sh boot | selfcheck | undo"; exit 2 ;;
esac
up() { cut -d' ' -f1 "$R/proc/uptime" 2>/dev/null; }
cpu_group() {  # the processor group this script runs in: /luc = with the boost of the stock start, /system/... = without
    { while IFS=: read -r cg_n cg_c cg_p; do
        case ",$cg_c," in *,cpu,*) echo "$cg_p"; break ;; esac
    done < "$R/proc/self/cgroup"; } 2>/dev/null
}
say() { echo "$(up) $*" >> "$LOG"; echo "$ID: $*"; }
md5() { md5sum "$1" 2>/dev/null | cut -c1-32; }
listed() { grep " $2\$" "$1" 2>/dev/null | head -n 1 | cut -c1-32; }   # listed LIST NAME -> its MD5
other_ns() {   # in a mount namespace other than PID 1's? (only selfcheck.sh runs us so)
    ns_a=$(readlink "$R/proc/self/ns/mnt" 2>/dev/null)
    ns_b=$(readlink "$R/proc/1/ns/mnt" 2>/dev/null)
    [ -n "$ns_a" ] && [ -n "$ns_b" ] && [ "$ns_a" != "$ns_b" ]
}
ui_pid() {     # the interface master's pid; selfcheck may skip it, and only in a namespace of its own
    if [ -n "${NACU09_IGNORE_UI:-}" ] && other_ns; then
        return 0
    fi
    pidof UIFwkMasterProcess 2>/dev/null
}
# a mount made from a file that has been replaced since (install.sh: a new file and mv) shows its
# mount point in /proc/mounts as "<path>\040(deleted)" on this kernel - it is mounted all the same
mounted() { grep -q -F -e " $1 " -e " $1\\040(deleted) " "$R/proc/mounts" 2>/dev/null; }
ours() { grep -E 'nacu09|libUniversePlugin_Pixel|SETTINGS_0013SkinLogic|Pixel_hd/assets/images|libHMIMasterLib|libSettingsAppLogic' "$R/proc/mounts" 2>/dev/null; }
record() {     # one line per boot into state/boots.log (boot mode only), the last 30 kept
    [ "$MODE" = boot ] || return 0
    mkdir -p "$ST" 2>/dev/null
    { tail -n 29 "$ST/boots.log" 2>/dev/null; echo "$(date '+%F %T') up $(up) s: $*"; } > "$ST/boots.log.new" 2>/dev/null &&
        mv -f "$ST/boots.log.new" "$ST/boots.log" 2>/dev/null
}
to_disk() {    # this file (or folder) of ours on the disk now - not everything the NAC has written, as sync does:
               # at a boot that can take seconds, and the interface waits for this script
    fsync "$1" 2>/dev/null || sync
}
set_pending() {   # the guard's count of unconfirmed boots (boot mode only)
    [ "$MODE" = boot ] || return 0
    if [ "$1" = 0 ]; then rm -f "$ST/pending"; to_disk "$ST"; else echo "$1" > "$ST/pending"; to_disk "$ST/pending"; fi
}

undo() {    # takes every mount of ours off (stacked ones too), the one inside our tree first (and
            # its copy under /opt, should one ever get there - checked after the mounts);
            # 1 if anything of ours is left (also takes off the 4 mounts of version 1.0.1 and older)
    for m in "$SETLIB" "$MASTER" "$INSIDE" "$OURIMG/$STOCKDIR" "$IMAGES" "$QML" "$PLUGIN" "$OURVIEW" "$ORIGIMG"; do
        k=0
        while mounted "$m" && [ "$k" -lt 4 ]; do
            umount "$m" 2>/dev/null || umount -l "$m" 2>/dev/null
            k=$((k + 1))
        done
    done
    if [ -n "$(ours)" ]; then
        say "!! after undo something of ours is still mounted:"
        ours | tee -a "$LOG" | sed "s/^/$ID:     /"
        return 1
    fi
    say "undo: none of our mounts left"
    return 0
}

if [ "$MODE" = undo ]; then
    undo
    exit $?
fi

mkdir -p "$TMPD" 2>/dev/null
cg=$(cpu_group)
say "start ($MODE, pid $$, processor group ${cg:-unknown})"
if [ "$MODE" = selfcheck ] && ! other_ns; then
    say "!! selfcheck outside a mount namespace of its own - nothing done"
    exit 1
fi
if [ -n "${NACU09_IGNORE_UI:-}" ] && ! other_ns; then
    say "NACU09_IGNORE_UI ignored: not in a mount namespace of its own"
fi

# ---- 0. the switch, the boot guard ----------------------------------------------
n=0
if [ "$MODE" = boot ]; then
    if [ -e "$D/DISABLED" ]; then
        say "DISABLED - nothing done, this boot is stock"; record "DISABLED - stock"; exit 0
    fi
    if [ -e "$ST/tripped" ]; then
        say "!! switched off by the boot guard: $(cat "$ST/tripped" 2>/dev/null) - stock (run install.sh to try again)"
        record "guard: off - stock"; exit 0
    fi
    n=$(cat "$ST/pending" 2>/dev/null)
    case "$n" in ''|*[!0-9]*) n=0 ;; esac
    if [ "$n" -ge "$GUARD_MAX" ]; then
        mkdir -p "$ST" 2>/dev/null
        echo "$(date '+%F %T'): $n boots in a row with 09 were not confirmed (the interface master alive at 45 s of uptime)" > "$ST/tripped"
        to_disk "$ST/tripped"
        say "!! boot guard: $n boots in a row with 09 were not confirmed - 09 switched itself OFF; stock from now on (run install.sh to try again)"
        record "guard: tripped now ($n unconfirmed) - stock"
        exit 0
    fi
fi

# ---- 1. everything checked before anything is done ---------------------------------
p=$(ui_pid)
if [ -n "$p" ]; then
    say "!! the interface master runs already (pid $p) - too late for this boot, nothing done"
    record "too late (interface master running) - stock"
    exit 0
fi
# the stock theme module: one of stock.md5 (one a firmware) - want_p is the one of this NAC, or empty
want_p=; got_p=$(md5 "$PLUGIN")
for s in $(grep " libUniversePlugin_Pixel.so\$" "$D/stock.md5" 2>/dev/null | cut -c1-32); do
    [ "$s" = "$got_p" ] && want_p=$s
done
want_q=$(listed "$D/stock.md5" SETTINGS_0013SkinLogic.qml)
want_w=$(listed "$D/payload.md5" nacu09-pixelwrap.so)
want_o=$(listed "$D/payload.md5" SETTINGS_0013SkinLogic.qml)
want_s=$(listed "$D/themes09-check.md5" "stock/ambiance_1/$PROBE")
want_7=$(listed "$D/themes09-check.md5" "images/ambiance_7/$PROBE")
want_8=$(listed "$D/themes09-check.md5" "images/ambiance_8/$PROBE")
fail=
[ -n "$want_p" ] || fail="$fail stock-module"
[ -n "$want_q" ] && [ "$(md5 "$QML")" = "$want_q" ] || fail="$fail stock-menu-QML"
[ -n "$want_s" ] && [ "$(md5 "$IMAGES/ambiance_1/$PROBE")" = "$want_s" ] || fail="$fail stock-pictures"
{ [ -e "$IMAGES/ambiance_7" ] || [ -e "$IMAGES/ambiance_8" ]; } && fail="$fail stock-has-ambiance_7-or-8"
[ -n "$want_p" ] && [ "$(md5 "$COPY")" = "$want_p" ] || fail="$fail stock-copy"
[ -n "$want_w" ] && [ "$(md5 "$D/nacu09-pixelwrap.so")" = "$want_w" ] || fail="$fail wrapper"
[ -n "$want_o" ] && [ "$(md5 "$D/SETTINGS_0013SkinLogic.qml")" = "$want_o" ] || fail="$fail our-menu-QML"
[ -n "$want_7" ] && [ "$(md5 "$OURIMG/ambiance_7/$PROBE")" = "$want_7" ] || fail="$fail our-pictures-7"
[ -n "$want_8" ] && [ "$(md5 "$OURIMG/ambiance_8/$PROBE")" = "$want_8" ] || fail="$fail our-pictures-8"
# our tree of this version: the empty folder the stock one is bound onto (a tree of 1.0.1 has none)
[ -d "$OURIMG/$STOCKDIR" ] && [ -z "$(ls -A "$OURIMG/$STOCKDIR" 2>/dev/null)" ] || fail="$fail our-stock-folder"
[ -n "$(ours)" ] && fail="$fail already-mounted"
if [ -n "$fail" ]; then
    say "!! checks failed:$fail - nothing done, this boot is stock"
    record "checks failed:$fail - stock"
    exit 0
fi
want_m=6; want_a=; want_t=
if [ -f "$ALLCOPY" ]; then       # all 8 themes: a good copy, made from the library this NAC has now
    want_a=$(listed "$D/all/md5" copy); want_l=$(listed "$D/all/md5" stock)
    want_t=$(listed "$D/all/md5s" copy); want_u=$(listed "$D/all/md5s" stock)
    if [ -n "$want_a" ] && [ -n "$want_l" ] && [ "$(md5 "$ALLCOPY")" = "$want_a" ] && [ "$(md5 "$MASTER")" = "$want_l" ] &&
        [ -n "$want_t" ] && [ -n "$want_u" ] && [ "$(md5 "$SETCOPY")" = "$want_t" ] && [ "$(md5 "$SETLIB")" = "$want_u" ]; then want_m=8
    else say "!! a copy of the interface or settings library is missing, damaged or made from another one - only the coded themes (run install.sh again)"; want_a=; fi
fi
say "checked: the stock files and ours are as listed"
# (the picture trees an update left behind - images.old-* - are deleted by confirm.sh after
# the boot is confirmed: deleting thousands of files here delays the mounts by seconds)
# the wrapper of every interface process writes into this one log
[ -e "$WRAPLOG" ] || { : > "$WRAPLOG" && chmod 666 "$WRAPLOG"; } 2>/dev/null

# ---- 2. this boot counts for the guard from here on --------------------------------
set_pending $((n + 1))
trap 'say "!! stopped by a signal - taking our mounts off"; undo; set_pending "$n"; record "stopped by a signal - stock"; exit 1' TERM INT HUP
[ "$MODE" = boot ] && say "counted for the boot guard: $((n + 1))"
giveup() {     # giveup REASON: every mount off, the boot goes on stock and is not counted
    say "!! $1 - everything taken off, this boot is stock"
    undo
    set_pending "$n"
    record "$1 - stock"
    exit 0
}

# ---- 3. the stock pictures and ours, each seen privately in /run/nacu09 --------------
mkdir -p "$ORIGIMG" "$OURVIEW" 2>/dev/null
mount --bind "$IMAGES" "$ORIGIMG" || giveup "cannot bind the stock picture folder aside"
mount --make-private "$ORIGIMG" || giveup "cannot make the picture view private"
[ "$(md5 "$ORIGIMG/ambiance_1/$PROBE")" = "$want_s" ] || giveup "the private picture view does not show the stock pictures"
mount --bind "$OURIMG" "$OURVIEW" || giveup "cannot bind our picture folder aside"
mount --make-private "$OURVIEW" || giveup "cannot make the view of our pictures private"
[ "$(md5 "$OURVIEW/ambiance_7/$PROBE")" = "$want_7" ] || giveup "the private view of our pictures does not show them"
say "1/3 stock pictures seen privately at /run/nacu09/orig-images, ours at /run/nacu09/our-images"

# ---- 4. our four mounts ------------------------------------------------------------
mount -o bind "$D/nacu09-pixelwrap.so" "$PLUGIN" || giveup "cannot lay the wrapper over the theme module"
mount -o bind "$D/SETTINGS_0013SkinLogic.qml" "$QML" || giveup "cannot lay the menu QML over"
mount -o bind "$OURVIEW" "$IMAGES" || giveup "cannot lay our picture folder over"
mount -o bind "$ORIGIMG" "$INSIDE" || giveup "cannot bind the stock pictures inside our picture folder"
if [ "$want_m" = 8 ]; then
    mount -o bind "$ALLCOPY" "$MASTER" || giveup "cannot lay the interface library with all themes over"
    mount -o bind "$SETCOPY" "$SETLIB" || giveup "cannot lay the settings library over"
fi
say "2/3 wrapper, menu QML and picture folder laid over; the stock pictures bound inside it ($STOCKDIR)$([ "$want_m" = 8 ] && echo "; the interface and settings libraries with all 8 themes")"

# ---- 5. everything again, AFTER all mounts ------------------------------------------
bad=
[ "$(md5 "$PLUGIN")" = "$want_w" ] || bad="$bad module-path-not-wrapper"
[ "$(md5 "$QML")" = "$want_o" ] || bad="$bad QML-path-not-ours"
[ "$(md5 "$IMAGES/ambiance_7/$PROBE")" = "$want_7" ] || bad="$bad pictures-7"
[ "$(md5 "$IMAGES/ambiance_8/$PROBE")" = "$want_8" ] || bad="$bad pictures-8"
[ "$(md5 "$INSIDE/ambiance_1/$PROBE")" = "$want_s" ] || bad="$bad stock-pictures-not-inside"
[ "$(md5 "$IMAGES/ambiance_1/$PROBE")" = "$want_s" ] || bad="$bad stock-pictures-not-reached"
[ "$(md5 "$ORIGIMG/ambiance_1/$PROBE")" = "$want_s" ] || bad="$bad private-view-changed"
{ [ -e "$ORIGIMG/ambiance_7" ] || [ -e "$ORIGIMG/ambiance_8" ]; } && bad="$bad private-view-got-ours"
[ -e "$OURIMG/$STOCKDIR/ambiance_1" ] && bad="$bad stock-pictures-reached-opt"
[ "$(md5 "$COPY")" = "$want_p" ] || bad="$bad stock-copy-changed"
c=$(ours | grep -c .)
[ "$want_m" = 6 ] || [ "$(md5 "$MASTER")" = "$want_a" ] || bad="$bad interface-library-not-ours"
[ "$want_m" = 6 ] || [ "$(md5 "$SETLIB")" = "$want_t" ] || bad="$bad settings-library-not-ours"
[ "$c" = "$want_m" ] || bad="$bad our-mounts=$c"
if [ -n "$bad" ]; then
    ours >> "$LOG"
    giveup "after the mounts:$bad"
fi
trap - TERM INT HUP
if [ "$MODE" = selfcheck ]; then
    say "3/3 after the mounts: all checked, $want_m mounts (the selfcheck does not look at the interface master)"
else
    p=$(ui_pid)
    say "3/3 after the mounts: all checked, $want_m mounts; interface master ${p:+RUNNING (pid $p)}${p:-not started yet}"
fi
ours >> "$LOG"
say "done - a reboot puts everything back"
record "applied (unconfirmed boots: $((n + 1)))"
exit 0
