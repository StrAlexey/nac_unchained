#!/bin/sh
# ============================================================================
# NAC UNCHAINED - 09 Themes Menus - confirm.sh (version 1.0.7, 23.12: names the
# programs that have the stock theme module instead of ours; version 1.0.4, 16.12:
# also deletes the picture trees an update left behind, after the boot is
# confirmed; version 1, 01.12)
# Run at every boot by nacu09-confirm.service, after the interface master has
# started (Type=simple: nothing waits for it). For the boot guard of apply.sh:
# when this boot applied 09 (our mounts are there and state/pending counts this
# boot) and the interface master is alive at CONFIRM_AT seconds of uptime, the
# boot is healthy - state/pending is cleared. The master restarts the whole NAC
# when it fails (OnFailure=recovery@...:1), so a master that is still there then
# did not fail. Otherwise nothing is cleared, and apply.sh switches 09 off after
# GUARD_MAX such boots in a row.
# It also says which programs have the stock theme module itself: they started before
# our files were laid over and keep it until the next boot (slots 3, 5, 7 and 8 in the
# stock colours: RED, DICHROIQUE, BLUE, BLUE). nacu09-themes.service stands before every
# program that takes the module, so there should be none - until 1.0.6 there were some,
# and nothing told (bench 23.12: climate, sound and CarPlay).
# A confirmed boot also deletes the picture trees an update left behind
# (images.old-*: install.sh moves a tree in use aside) - here, not before the
# mounts, where deleting thousands of files held up the boot; a tree that is
# still mounted (an install during the first 45 s) is kept for a later boot.
# Writes one line into state/boots.log. NACU_ROOT / NACU_TMP / NACU09_SLEEP are
# only for tests on a PC.
# ============================================================================
R=${NACU_ROOT:-}
TMPD=${NACU_TMP:-/tmp}
ID=09-themes-menus
D=$R/opt/nac-unchained/features/$ID
ST=$D/state
CONFIRM_AT=45
MODULE=/usr/lib/ovip/Universes/libUniversePlugin_Pixel.so      # its path as the programs map it
LOG=$TMPD/nacu09-apply.log
up() { cut -d' ' -f1 "$R/proc/uptime" 2>/dev/null | cut -d. -f1; }
say() { echo "$(up) confirm: $*" >> "$LOG"; echo "$ID: confirm: $*"; }
ours() { grep -E 'nacu09|libUniversePlugin_Pixel|SETTINGS_0013SkinLogic|Pixel_hd/assets/images|libHMIMasterLib|libSettingsAppLogic' "$R/proc/mounts" 2>/dev/null; }
record() {
    { tail -n 29 "$ST/boots.log" 2>/dev/null; echo "$(date '+%F %T') up $(up) s: $*"; } > "$ST/boots.log.new" 2>/dev/null &&
        mv -f "$ST/boots.log.new" "$ST/boots.log" 2>/dev/null
}

[ -d "$ST" ] || exit 0
[ -n "$(ours)" ] || exit 0              # this boot applied nothing: nothing to confirm
[ -e "$ST/pending" ] || exit 0          # ... or it is not counted
k=0
while [ "$(up)" -lt "$CONFIRM_AT" ] 2>/dev/null && [ "$k" -lt 200 ]; do
    sleep "${NACU09_SLEEP:-5}"
    k=$((k + 1))
done
p=$(pidof UIFwkMasterProcess 2>/dev/null)
if [ -z "$p" ]; then
    say "!! no interface master at $(up) s - this boot is not confirmed"
    record "not confirmed: no interface master"
    exit 0
fi
w=no
grep -q "$MODULE" "$R/proc/${p%% *}/maps" 2>/dev/null &&
    grep -q "$ID/stock/libUniversePlugin_Pixel.so" "$R/proc/${p%% *}/maps" 2>/dev/null && w=yes
# every process with a theme module: ours has the copy of the stock module (in our folder) in it, the
# wrapper loads it; without the copy it has the stock module itself - or it is loading ours just now:
# then the file at the module's path is our wrapper, known by its number
own=$(ls -i "$D/nacu09-pixelwrap.so" 2>/dev/null | awk '{ print $1 }')
c=0; s=0; names=
for m in $(grep -l libUniversePlugin_Pixel.so "$R"/proc/[0-9]*/maps 2>/dev/null); do
    if grep -q "$ID/stock/libUniversePlugin_Pixel.so" "$m" 2>/dev/null; then
        c=$((c + 1))
    elif awk -v p="$MODULE" -v own="$own" '$6 == p && $5 != own { f = 1 } END { exit !f }' "$m" 2>/dev/null; then
        s=$((s + 1)); names="$names${names:+ }$(cat "${m%/maps}/comm" 2>/dev/null)"
    fi
done
rm -f "$ST/pending"
sync
say "healthy at $(up) s: interface master pid ${p%% *} (wrapper and stock module in it: $w), processes with the wrapper: $c - the boot guard count is cleared"
if [ "$s" = 0 ]; then
    record "confirmed: master alive, wrapper in it: $w, processes with the wrapper: $c, with the stock module: 0"
else
    say "!! $s program(s) started before our files were laid over and have the stock theme module until the next boot: $names - slots 3, 5, 7 and 8 show there in the stock colours"
    record "confirmed: master alive, wrapper in it: $w, processes with the wrapper: $c, !! with the stock module: $s ($names)"
fi
# the picture trees an update left behind; a mount made from one names it in mountinfo
for old in "$D"/images.old-*; do
    [ -d "$old" ] || continue
    if grep -q -F "/$ID/${old##*/}" "$R/proc/self/mountinfo" 2>/dev/null; then
        say "${old##*/} is still mounted - kept for a later boot"
    else
        rm -rf "$old" && say "old picture tree ${old##*/} deleted"
    fi
done
exit 0
