#!/bin/sh
# ============================================================================
# NAC UNCHAINED - 12 Hotspot at the start - check-clean.sh (version 1, 25.12)
# READ-ONLY: does feature 12 leave anything on this NAC? Run as root after
# uninstall.sh (or any time - it only reports):
#     sh 12_Hotspot_AutoStart/check-clean.sh
# 12 changes no stock file and keeps no backups: only its own names are looked for.
# Lines: OK / LEFT (a trace of 12) / INFO. Exit code: 0 when nothing is left.
# ============================================================================
PKG=$(cd "$(dirname "$0")/.." && pwd)        # the copied NAC_UNCHAINED folder
LEFT=0
ok()   { echo "  OK    $*"; }
left() { echo "  LEFT  $*"; LEFT=$((LEFT + 1)); }
[ "$(id -u)" = 0 ] || { echo "run as root"; exit 1; }
echo "NAC UNCHAINED / 12 - traces of feature 12 on this NAC (read-only)"
for f in /etc/systemd/system/nacu-hotspot.service /etc/systemd/system/multi-user.target.wants/nacu-hotspot.service \
         /opt/nac-unchained/features/12-hotspot-autostart /tmp/nacu12-hotspot.log /tmp/nacu12-done; do
    if [ -e "$f" ] || [ -L "$f" ]; then left "$f"; else ok "$f absent"; fi
done
found=$(find /bin /sbin /lib /usr /etc /opt /var /home/root 2>/dev/null | grep -v "^$PKG/" | grep -E 'nacu12|nacu-hotspot|12-hotspot-autostart' |
        grep -v -e '^/etc/systemd/system/nacu-hotspot.service$' -e '^/etc/systemd/system/multi-user.target.wants/nacu-hotspot.service$' -e '^/opt/nac-unchained/features/12-hotspot-autostart')
if [ -z "$found" ]; then ok "no other file with our names"; else for f in $found; do left "a file with our name: $f"; done; fi
if ps 2>/dev/null | grep -v grep | grep -q 'hotspot-run\.sh'; then left "hotspot-run.sh is running"; else ok "hotspot-run.sh is not running"; fi
f=$(ls /opt/nac-unchained/features 2>/dev/null | tr '\n' ' ')
[ -z "$f" ] || echo "  INFO  other features installed: $f- the shared framework stays for them"
echo
if [ "$LEFT" = 0 ]; then echo "RESULT: no trace of feature 12 (it changes no stock file and keeps no backups)"
else echo "RESULT: $LEFT trace(s) of feature 12 - see the LEFT lines"; fi
[ "$LEFT" = 0 ]
