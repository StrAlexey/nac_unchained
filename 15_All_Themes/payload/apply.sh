#!/bin/sh
# 15 All themes: at every start, after 09 and before the interface, lays the two copies over the libraries for this boot (bind
# mounts: no file of the firmware is written, a reboot takes them away). Both or neither. Only when 09 has laid its themes over:
# the start guard of 09 (off after 3 starts without a living interface) so switches this off too.
. "${0%/*}/libs.sh"; L=$T/nacu15-themes.log
say() { echo "$(cut -d' ' -f1 "$R/proc/uptime" 2>/dev/null) $*" >> "$L"; echo "15-all-themes: $*"; }
off() { for m in "$S" "$M"; do n=0; while grep -q -F -e " $m " -e " $m\\040(deleted) " "$R/proc/mounts" && [ $n -lt 4 ]; do umount "$m" 2>/dev/null || umount -l "$m" 2>/dev/null; n=$((n + 1)); done; done; }
[ "$1" = boot ] || { echo "run by nacu15-themes.service"; exit 2; }
switch || { say "switched off"; exit 0; }
themes || { say "09 has not laid its themes over on this boot: nothing done"; exit 0; }
[ -z "$(pidof UIFwkMasterProcess 2>/dev/null)" ] || { say "!! the interface runs already: too late for this boot"; exit 0; }
there && { say "all 8 themes are there already"; exit 0; }
stock || { say "!! the libraries are not those of the firmware 44.06.44.22: nothing done"; exit 0; }
copies || { say "!! the copies are missing or damaged: nothing done (sh $D/feature-apply.sh)"; exit 0; }
trap 'say "!! stopped: taken off again"; off; exit 1' TERM INT HUP
if mount -o bind "$MC" "$M" && mount -o bind "$SC" "$S" && there; then say "all 8 themes laid over"
else say "!! not laid over, taken off again: only the coded themes"; off; fi
exit 0
