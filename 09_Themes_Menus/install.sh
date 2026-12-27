#!/bin/sh
# ============================================================================
# NAC UNCHAINED - 09 Themes Menus - installer (version 1.3, 23.12:
# the stock theme module of firmware 44.07.05.22 and 44.02.16.52 is known too;
# version 1.2, 22.12: every file is
# copied whole or not at all, compared; version 1.1, 18.12: the stock theme
# module of firmware 44.06.44.22 is known too - stock.md5 lists one a firmware - and
# the firmware is shown and the yes asked (_framework/fw-detect.sh); version 1.0.1, 07.12: the output
# in the style of the other features - the selfcheck in two lines, what to see
# after the reboot, the logs; what it does is unchanged; version 1, 01.12)
# Run as root ON THE NAC, from the copied NAC_UNCHAINED folder:
#     sh 09_Themes_Menus/install.sh [--no-reboot]
# What it does (Pixel = the Peugeot look, firmware 44.07.33.32, 44.07.05.22, 44.06.44.22 or 44.02.16.52):
#  - theme slots 3 and 5 swap places: slot 3 is DICHROIQUE, slot 5 RED, and the
#    NAC sends the cluster 03 for DICHROIQUE and 05 for RED;
#  - theme slots 7 and 8 become real themes: the Pixel design in the colours of
#    the DS themes SAPPHIRE and CASHMERE (pictures, theme colours, style colours);
#  - the theme menu names them all;
#  - the menu shows all 8 themes, also those not coded in the car (firmware
#    44.06.44.22; ALL_THEMES in the config, allthemes.sh; 24.12). The config is
#    kept when 09 is installed again; --reset puts the package's one back.
# How: at every boot, before the interface starts, our unit lays our files over
# the stock ones for that boot (bind mounts: the theme module, the theme menu,
# the Pixel picture folder). No stock file is ever written. Uninstalling and a
# reboot bring the NAC back to stock.
# Before it switches anything on, it checks the payload (MD5), the stock files of
# this NAC and then runs the whole chain once in a mount namespace of its own
# (nothing the interface sees changes). If anything is not as expected, the
# feature stays off and the NAC is as before.
# Safe to run again (update / repair); also clears the boot guard (a new try).
# Independent of every other NAC UNCHAINED feature, in any combination and order:
# only files with our own names are added (two units, two links in the stock
# focussed.target.wants, /opt/nac-unchained/features/09-themes-menus).
# Needs a reboot at the end (--no-reboot: do not ask, used by install-all.sh):
# the themes change with the next boot; nothing changes before.
# NACU_ROOT / NACU_TMP are only for tests on a PC (empty on the NAC).
# ============================================================================
R=${NACU_ROOT:-}
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/.." && pwd)
ID=09-themes-menus
FEAT=$R/opt/nac-unchained/features/$ID
PL=$HERE/payload
PLUGIN=$R/usr/lib/ovip/Universes/libUniversePlugin_Pixel.so
QML=$R/mnt/mmc_ovip/media/datastore/ui/HMIApplications/Settings/qml/SettingsHMILib/SETTINGS_0013SkinLogic.qml
IMAGES=$R/mnt/mmc_ovip/media/datastore/ui/HMIResources/Universes/Pixel_hd/assets/images
TEXT="feature-apply.sh apply.sh allthemes.sh selfcheck.sh confirm.sh nacu09-themes.service nacu09-confirm.service SETTINGS_0013SkinLogic.qml stock.md5 themes09-check.md5"
BIN="nacu09-pixelwrap.so nacu09-nscall.so"
ASK=1; RESET=0
for a in "$@"; do
    case "$a" in
        --no-reboot) ASK=0 ;;
        --reset) RESET=1 ;;
    esac
done

say() { echo "[NAC UNCHAINED/09] $*"; }
die() { echo "[NAC UNCHAINED/09] ERROR: $*" >&2; exit 1; }
md5() { md5sum "$1" 2>/dev/null | cut -c1-32; }
md5t() { sed 's/\r$//' "$1" 2>/dev/null | md5sum | cut -c1-32; }     # a text file, without CR line ends
listed() { grep " $2\$" "$1" 2>/dev/null | head -n 1 | cut -c1-32; }
ours() { grep -E 'nacu09|libUniversePlugin_Pixel|SETTINGS_0013SkinLogic|Pixel_hd/assets/images|libHMIMasterLib|libSettingsAppLogic' "$R/proc/mounts" 2>/dev/null; }
pics_ok() {   # pics_ok DIR: the pictures listed as images/... in themes09-check.md5, checked in DIR
    po_bad=0
    while read -r po_sum po_name; do
        case "$po_name" in images/*) ;; *) continue ;; esac
        [ "$(md5 "$1/${po_name#images/}")" = "$po_sum" ] || po_bad=1
    done < "$PL/themes09-check.md5"
    return $po_bad
}

[ -n "$R" ] || [ "$(id -u)" = 0 ] || die "run as root"
# bin/ and payload/ of this folder may be packed into pack.bin (a file an owner may change or replace lies next to
# it): then they are opened into a folder in the RAM, which goes when this script ends (_framework/open.sh), and $SRC is
# that folder. Without pack.bin $SRC is this folder itself
SRC=$HERE
if [ -f "$HERE/pack.bin" ]; then
    [ -f "$ROOT/_framework/open.sh" ] || die "_framework/open.sh not found - copy the whole NAC_UNCHAINED folder"
    . "$ROOT/_framework/open.sh"
    nacu_open "$HERE" || die "$NACU_OPEN_WHY. Nothing installed."
fi
PL=$SRC/payload
for f in $TEXT $BIN themes09.tar payload.md5 config; do
    [ -f "$PL/$f" ] || die "payload/$f not found next to install.sh - copy the whole folder"
done
[ -f "$ROOT/_framework/install-framework.sh" ] || die "_framework/ not found - copy the whole NAC_UNCHAINED folder"

# ---- 1. the payload as built (FTP in ASCII mode breaks binaries) --------------------
for f in $TEXT $BIN themes09.tar; do
    want=$(listed "$PL/payload.md5" "$f")
    case " $BIN themes09.tar " in *" $f "*) got=$(md5 "$PL/$f") ;; *) got=$(md5t "$PL/$f") ;; esac
    [ -n "$want" ] && [ "$got" = "$want" ] ||
        die "payload/$f is not as built (MD5 $got, expected $want) - copy the folder again (FTP: binary mode). Nothing installed."
done

# ---- 2. the stock files this feature was made for (firmware 44.07.33.32, 44.07.05.22, 44.06.44.22 or 44.02.16.52) ------------
# the stock theme module: stock.md5 lists one a firmware (the menu QML and the pictures are the same
# in all of them). want_p = the one of this NAC; while 09 is active on this boot the module lies under our
# wrapper: then the one of its copy, which apply.sh checked against the module before laying the wrapper
want_p=
if [ -n "$(ours)" ]; then got_p=$(md5 "$FEAT/stock/libUniversePlugin_Pixel.so"); else got_p=$(md5 "$PLUGIN"); fi
for s in $(grep " libUniversePlugin_Pixel.so\$" "$PL/stock.md5" 2>/dev/null | cut -c1-32); do
    [ "$s" = "$got_p" ] && want_p=$s
done
want_q=$(listed "$PL/stock.md5" SETTINGS_0013SkinLogic.qml)
if [ -n "$(ours)" ]; then
    say "09 is active on this boot: the stock files are checked by the selfcheck below"
else
    [ -n "$want_p" ] ||
        die "the theme module of this NAC ($PLUGIN) is not a known stock one (firmware 44.07.33.32, 44.07.05.22, 44.06.44.22 or 44.02.16.52) - nothing installed"
    [ "$(md5 "$QML")" = "$want_q" ] ||
        die "the theme menu of this NAC ($QML) is not the stock one (firmware 44.07.33.32, 44.07.05.22, 44.06.44.22 or 44.02.16.52) - nothing installed"
    while read -r s n; do
        case "$n" in stock/*) ;; *) continue ;; esac
        [ "$(md5 "$IMAGES/${n#stock/}")" = "$s" ] ||
            die "the Pixel picture ${n#stock/} of this NAC is not the stock one (firmware 44.07.33.32, 44.07.05.22, 44.06.44.22 or 44.02.16.52) - nothing installed"
    done < "$PL/themes09-check.md5"
    { [ -e "$IMAGES/ambiance_7" ] || [ -e "$IMAGES/ambiance_8" ]; } &&
        die "this NAC already has Pixel picture folders ambiance_7/8 - not stock; nothing installed"
fi

# which firmware this NAC runs: shown, and the yes asked (run by install-all.sh: only checked against
# the version that got the yes there) - _framework/fw-detect.sh. Nothing is written before this.
[ -f "$ROOT/_framework/fw-detect.sh" ] || die "_framework/fw-detect.sh not found - copy the whole current NAC_UNCHAINED folder"
. "$ROOT/_framework/fw-detect.sh"
fw_confirm 09 "$ROOT" 09 || exit 1

# ---- 3. the framework and our files (never written into a file that may be in use:
#      a new file and mv, the old one lives on for programs that have it open) -----------
# from here on it writes: a dropped telnet or SSH link must not cut it in the middle (_framework/hold.sh)
nacu_show() { :; }
if [ -f "$ROOT/_framework/hold.sh" ]; then . "$ROOT/_framework/hold.sh"; nacu_hold 09-install; fi
sh "$ROOT/_framework/install-framework.sh" || die "framework install failed"
mkdir -p "$FEAT/state" "$FEAT/stock" || die "cannot make $FEAT"
# off from here until the selfcheck has passed: if anything below fails, the framework's boot
# hook finds the feature DISABLED and enables nothing of it
touch "$FEAT/DISABLED" || die "cannot write in $FEAT"
die() { echo "[NAC UNCHAINED/09] ERROR: $* - 09 stays switched off (DISABLED); run install.sh again or uninstall.sh" >&2; exit 1; }
for f in $TEXT $BIN payload.md5; do
    # whole or not at all (compared: the NAC's sed does not report a write that failed on a full disk)
    to=${FEAT:?}/$f
    cp "$PL/$f" "$to.nacu09-new" &&
        case " $BIN " in
            *" $f "*) cmp -s "$PL/$f" "$to.nacu09-new" ;;
            *) sed -i 's/\r$//' "$to.nacu09-new" && sed 's/\r$//' "$PL/$f" | cmp -s - "$to.nacu09-new" ;;
        esac && mv -f "$to.nacu09-new" "$to" || { rm -f "$to.nacu09-new"; die "cannot copy $f (no room in /opt?)"; }
done
if [ "$RESET" = 0 ] && grep -q '^CONFIG_VERSION=1' "$FEAT/config" 2>/dev/null; then
    say "keeping your existing $FEAT/config (use --reset to overwrite)"
else
    sed 's/\r$//' "$PL/config" > "$FEAT/config.nacu09-new" && sed 's/\r$//' "$PL/config" | cmp -s - "$FEAT/config.nacu09-new" &&
        mv -f "$FEAT/config.nacu09-new" "$FEAT/config" || { rm -f "$FEAT/config.nacu09-new"; die "cannot copy config (no room in /opt?)"; }
fi
chmod 755 "$FEAT/allthemes.sh"
chmod 755 "$FEAT" "$FEAT/feature-apply.sh" "$FEAT/apply.sh" "$FEAT/selfcheck.sh" "$FEAT/confirm.sh"
chmod 644 "$FEAT/nacu09-pixelwrap.so" "$FEAT/nacu09-nscall.so" "$FEAT/SETTINGS_0013SkinLogic.qml"
# the copy of the stock theme module the wrapper loads (from this NAC, checked)
if [ "$(md5 "$FEAT/stock/libUniversePlugin_Pixel.so")" != "$want_p" ]; then
    [ -z "$(ours)" ] || die "09 is active on this boot and its copy of the stock module is damaged - reboot, then install again"
    cp "$PLUGIN" "$FEAT/stock/libUniversePlugin_Pixel.so.nacu09-new" &&
        [ "$(md5 "$FEAT/stock/libUniversePlugin_Pixel.so.nacu09-new")" = "$want_p" ] &&
        mv -f "$FEAT/stock/libUniversePlugin_Pixel.so.nacu09-new" "$FEAT/stock/libUniversePlugin_Pixel.so" ||
        { rm -f "$FEAT/stock/libUniversePlugin_Pixel.so.nacu09-new"; die "cannot copy the stock theme module"; }
fi
chmod 755 "$FEAT/stock"; chmod 644 "$FEAT/stock/libUniversePlugin_Pixel.so"
# the pictures of themes 7 and 8 (unpacked again only when they are not from this payload)
tarmd5=$(md5 "$PL/themes09.tar")
if [ "$(cat "$FEAT/images.stamp" 2>/dev/null)" = "$tarmd5" ] && pics_ok "$FEAT/images"; then
    say "the pictures of themes 7 and 8 are there already"
else
    say "unpacking the pictures of themes 7 and 8 (a few seconds)..."
    rm -rf "$FEAT/images.new"
    if ! mkdir -p "$FEAT/images.new" || ! tar -xf "$PL/themes09.tar" -C "$FEAT/images.new" ||
       [ ! -d "$FEAT/images.new/images" ] || ! pics_ok "$FEAT/images.new/images"; then
        rm -rf "$FEAT/images.new"
        die "cannot unpack the pictures (space on /opt?)"
    fi
    if [ -e "$FEAT/images" ]; then
        if [ -n "$(ours)" ]; then
            mv "$FEAT/images" "$FEAT/images.old-$$" || die "cannot move the old pictures aside"   # in use: confirm.sh deletes it after the next boot
        else
            rm -rf "$FEAT/images"
        fi
    fi
    mv "$FEAT/images.new/images" "$FEAT/images" && rmdir "$FEAT/images.new" && echo "$tarmd5" > "$FEAT/images.stamp" ||
        die "cannot put the pictures in place"
    say "pictures unpacked: $(find "$FEAT/images" -type f | wc -l) files, $(find "$FEAT/images" -type l | wc -l) links"
fi
# all 8 themes in the menu: a copy of this NAC's interface library (without it 09 works with the coded ones)
sh "$FEAT/allthemes.sh"; ALLRC=$?
[ "$ALLRC" != 2 ] || say "!! the menu will show only the themes coded in the car - the rest of 09 goes on"
sync
say "feature files copied to $FEAT"

# ---- 4. the whole chain once, in a mount namespace of its own ----------------------
rm -f "$FEAT/state/pending" "$FEAT/state/tripped"      # a new try, also after the boot guard
touch "$FEAT/DISABLED"                                 # (still) off until the selfcheck passes
sh "$FEAT/feature-apply.sh" > /dev/null                # ... so the units of an older install go now
say "selfcheck - the whole chain once, in a mount namespace of its own (nothing the interface sees changes)..."
if ! sh "$FEAT/feature-apply.sh" --selfcheck; then
    systemctl daemon-reload
    sync
    say "!! NOT INSTALLED: the selfcheck failed - see the lines above."
    say "!! 09 stays switched off (DISABLED): nothing of it starts at boot, the NAC stays stock."
    say "!! Send this whole output. Undo the rest: sh 09_Themes_Menus/uninstall.sh"
    exit 1
fi

# ---- 5. switched on: our units start at the next boot ----------------------------
rm -f "$FEAT/DISABLED"
sh "$FEAT/feature-apply.sh"; rc=$?
systemctl daemon-reload
sync
sh "$FEAT/feature-apply.sh" --status

if [ "$rc" != 0 ]; then
    say "!! NOT INSTALLED COMPLETELY - see the lines with !! above."
    say "!! Send this whole output. Undo the rest: sh 09_Themes_Menus/uninstall.sh"
    exit 1
fi
say "done. A REBOOT is needed: at the next boot our unit lays the theme files over before the interface starts;"
say "nothing has changed before the reboot."
say "after the reboot: in the theme menu 3 is DICHROIQUE (the cluster gets 03 with it), 5 RED,"
say "7 SAPPHIRE and 8 CASHMERE; 1, 2, 4 and 6 as before."
if [ "$ALLRC" = 0 ]; then say "The menu shows all 8 themes, also those not coded in the car."
else say "The menu shows only the themes coded in the car (telecoding: MENU_AMBIANCE_1...8)."; fi
say "status: sh /opt/nac-unchained/features/$ID/feature-apply.sh --status"
say "Logs: /tmp/nacu09-apply.log, /tmp/nacu09-pixelwrap.log, /tmp/nacu09-selfcheck.log; a line per boot: $FEAT/state/boots.log"
say "undo: sh 09_Themes_Menus/uninstall.sh"
nacu_show
[ "$ASK" = 1 ] || exit 0
printf "[NAC UNCHAINED/09] Reboot the NAC now? [y/N] "
read -r a
# over telnet the answer may arrive as "y" + carriage return: anything that starts with y counts
case "$a" in [yY]*) say "rebooting..."; sync
    # a session over SSH has no address of the system bus, and the NAC's reboot needs it
    DBUS_SYSTEM_BUS_ADDRESS=${DBUS_SYSTEM_BUS_ADDRESS:-unix:path=/run/dbus/system_bus_socket} reboot ||
        say "!! the NAC did not take the reboot - switch it off and on" ;;
esac
exit 0
