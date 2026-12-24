#!/bin/sh
# ============================================================================
# NAC UNCHAINED - 09 Themes Menus - allthemes.sh (version 2, 24.12: also the settings library)
# Which themes the menu offers is coded in the car: 8 values
# (MENU_AMBIANCE_1...8), and most cars have only 1 to 3 of them switched on, so
# themes 7 and 8 of 09 are not in the menu. The list is made at the start of the
# interface by AmbianceManager::loadNormalAmbiences in libHMIMasterLib: a theme
# whose value is not 1, or cannot be read, is left out. This script makes a COPY
# of that library of this NAC in our folder in which none is left out; apply.sh
# lays it over the stock one for the boot, like the other files of 09. Neither
# the stock library nor the coding of the car is changed.
#     sh allthemes.sh          make the copy (run by install.sh); says what it did
#     sh allthemes.sh --check  0 = the copy is there and belongs to this library
# Two instructions differ in the copy (firmware 44.06.44.22, the only one looked
# at so far; with another one there is no copy and only the coded themes show):
#   0x4f4d8  beq (value not read: leave the theme out)  -> no operation
#   0x4f650  bne (value is 1: take the theme)           -> always
# The settings library libSettingsAppLogic gets such a copy too (all or none: apply.sh
# lays both over or neither). The instrument cluster tells the NAC which themes it has
# coded, and with a theme in the menu that it has not the stock library hides the whole
# entry (seen in a car, 24.12). In the copy:
#   0x13e08  the menu entry shows whatever the cluster has
#   0x129dc, 0x12a74, 0x12f50...  a theme the cluster has not is set in the NAC all the
#            same, and the cluster gets the first theme it has (mostly 1)
#   0x126ac  at the start of the NAC such a theme is not replaced by the cluster's one
# Themes that the cluster has work as in the stock library: both screens change.
# ALL_THEMES=0 in ./config: no copy. Exit code: 0 a good copy, 1 none, 2 an error.
# NACU_ROOT is only for tests on a PC (empty on the NAC).
# ============================================================================
R=${NACU_ROOT:-}
ID=09-themes-menus
D=$R/opt/nac-unchained/features/$ID
LIB=$R/usr/lib/ovip/UIFramework/HMIMasterLib/libHMIMasterLib.so.1.0.0
COPY=$D/all/libHMIMasterLib.so.1.0.0
SUMS=$D/all/md5                 # "MD5 stock" and "MD5 copy"
SIZE=778560
SLIB=$R/usr/lib/ovip/Settings/SettingsAppLogicLib/libSettingsAppLogic.so.1.0.0
SCOPY=$D/all/libSettingsAppLogic.so.1.0.0
SSUMS=$D/all/md5s               # the same two lines for the settings library
SSTOCK=7fdd273b9b3b5311e8d92f0ff458e404; SNEW=e14995be2f9202fa33ec2b90ec50e137
W1=324808; O1=d7846c9a756230bbb048a632556b2101; N1=6a9460990962ee6f41d680939795de97
W2=325184; O2=d6a4b0239d4e3eb4ee3e4fa637e85a7a; N2=e2de786fe9ea585cee431863274ad845
ALL_THEMES=1
[ -r "$D/config" ] && eval "$(tr -d '\r' < "$D/config")"

say() { echo "$ID: $*"; }
md5() { md5sum "$1" 2>/dev/null | cut -c1-32; }
win() { dd if="$1" bs=1 skip="$2" count=32 2>/dev/null | md5sum | cut -c1-32; }
size() { wc -c < "$1" 2>/dev/null | tr -d ' '; }
sum() { grep " $1\$" "${2:-$SUMS}" 2>/dev/null | head -n 1 | cut -c1-32; }
good2() {       # the same for the settings library
    g_c=$(sum copy "$SSUMS"); g_l=$(md5 "$SLIB")
    [ "$g_c" = $SNEW ] && [ "$(sum stock "$SSUMS")" = $SSTOCK ] && [ "$(md5 "$SCOPY")" = $SNEW ] && { [ "$g_l" = $SSTOCK ] || [ "$g_l" = $SNEW ]; }
}
put() { printf "$2" | dd bs=1 seek="$1" 1<>"$SCOPY.new" 2>/dev/null; }
good1() {       # the copy is whole and was made from the library this NAC has (or lies over it now)
    g_c=$(sum copy); g_s=$(sum stock); g_l=$(md5 "$LIB")
    [ -n "$g_c" ] && [ -n "$g_s" ] && [ "$(md5 "$COPY")" = "$g_c" ] && { [ "$g_l" = "$g_s" ] || [ "$g_l" = "$g_c" ]; }
}
good() { good1 && good2; }
none() { rm -rf "${D:?}/all"; }

if [ "$ALL_THEMES" = 0 ]; then
    [ "${1:-}" = --check ] && exit 1
    # (a copy that lies over the library now goes with the mount: the file stays for the programs that have it open)
    none; say "ALL_THEMES=0 in the config - the menu shows the themes coded in the car"; exit 1
fi
if [ "${1:-}" = --check ]; then good; exit $?; fi
if good; then say "all 8 themes: the copies of the two libraries are there already"; exit 0; fi
if ! good2; then
    g_l=$(md5 "$SLIB")
    if [ "$g_l" != $SSTOCK ]; then
        none
        say "this NAC's settings library is not the one of firmware 44.06.44.22 - the menu shows only the themes coded in the car"
        exit 1
    fi
    mkdir -p "$D/all" && cp "$SLIB" "$SCOPY.new" || { none; say "!! cannot copy the settings library (no room in /opt?)"; exit 2; }
    put 81416 '\346\377\377\352'
    put 76252 '\000\000\240\341'
    put 76404 '\065\001\000\352'
    put 75436 '\067\002\000\352'
    put 77648 '\010\340\205\340\020\340\336\345\000\000\136\343\010\060\240\341\010\000\000\032\000\060\240\343\001\060\203\342\003\340\205\340\020\340\336\345\000\000\136\343\002\000\000\032\010\000\123\343\370\377\377\272\001\060'
    put 77702 '\240\343\004\060\315\345\271\376\377\352\001\200\107\342\007\000\130\343\004\000\000\212\007\200\204\340\020\200\330\345\000\000\130\343\001\160\240\003\001\000\000\012\000\200\165\342\005\160\270\340\275\375\377\352'
    if [ "$(md5 "$SCOPY.new")" != $SNEW ]; then
        none; say "!! the copy of the settings library is not as expected (no room in /opt?) - only the coded themes"; exit 2
    fi
    chmod 755 "$D/all" "$SCOPY.new"
    { echo "$SSTOCK stock"; echo "$SNEW copy"; } > "$SSUMS" && mv -f "$SCOPY.new" "$SCOPY" && sync && good2 ||
        { none; say "!! cannot write the copy of the settings library - only the coded themes"; exit 2; }
    if good1; then say "all 8 themes: a copy of this NAC's settings library made; the one of the interface library is there already"; exit 0; fi
fi
if [ "$(size "$LIB")" != $SIZE ] || [ "$(win "$LIB" $W1)" != "$O1" ] || [ "$(win "$LIB" $W2)" != "$O2" ]; then
    none
    say "this NAC's interface library is not the one of firmware 44.06.44.22 - the menu shows only the themes coded in the car"
    exit 1
fi
rm -f "$COPY" "$COPY.new" "$COPY.back" "$SUMS"
mkdir -p "$D/all" && cp "$LIB" "$COPY.new" || { none; say "!! cannot copy the interface library (no room in /opt?)"; exit 2; }
printf '\000\000\240\341' | dd bs=1 seek=324824 1<>"$COPY.new" 2>/dev/null       # mov r0, r0
printf '\233\000\000\352' | dd bs=1 seek=325200 1<>"$COPY.new" 2>/dev/null       # b instead of bne, the same place
# our 8 bytes and nothing else: with the stock ones put back it must be the stock library again
cp "$COPY.new" "$COPY.back" &&
    printf '\147\000\000\012' | dd bs=1 seek=324824 1<>"$COPY.back" 2>/dev/null &&
    printf '\233\000\000\032' | dd bs=1 seek=325200 1<>"$COPY.back" 2>/dev/null
if ! cmp -s "$COPY.back" "$LIB" || [ "$(win "$COPY.new" $W1)" != "$N1" ] || [ "$(win "$COPY.new" $W2)" != "$N2" ]; then
    none; say "!! the copy of the interface library is not as expected (no room in /opt?) - only the coded themes"; exit 2
fi
rm -f "$COPY.back"
chmod 755 "$D/all" "$COPY.new"
{ echo "$(md5 "$LIB") stock"; echo "$(md5 "$COPY.new") copy"; } > "$SUMS" && mv -f "$COPY.new" "$COPY" && sync && good ||
    { none; say "!! cannot write the copy of the interface library - only the coded themes"; exit 2; }
say "all 8 themes: copies of this NAC's interface and settings libraries made (the stock ones are not touched)"
exit 0
