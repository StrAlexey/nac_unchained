#!/bin/sh
# ============================================================================
# NAC UNCHAINED - 11 Wireless CarPlay track - uninstaller
# Run as root ON THE NAC:   sh 11_Wireless_CarPlay_Track/uninstall.sh [--no-reboot]
# Removes only this feature's own files; no stock file was changed. Our library
# stays in the running CarPlay service until the reboot.
# Other NAC UNCHAINED features keep working. The shared framework goes too only
# when no feature is left.
# NACU_ROOT is only for tests on a PC (empty on the NAC).
# ============================================================================
R=${NACU_ROOT:-}
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/.." && pwd)
BASE=$R/opt/nac-unchained
FEAT=$BASE/features/11-cp-track
TMPD=${NACU_TMP:-$R/tmp}
ASK=1; [ "$1" = "--no-reboot" ] && ASK=0
say() { echo "[NAC UNCHAINED/11] $*"; }

[ -n "$R" ] || [ "$(id -u)" = 0 ] || { echo "run as root" >&2; exit 1; }
mount -o remount,rw /

# a damaged installation (no feature-apply.sh there): undo with the one from this folder
if [ ! -f "$FEAT/feature-apply.sh" ]; then
    mkdir -p "$FEAT" && sed 's/\r$//' "$HERE/payload/feature-apply.sh" > "$FEAT/feature-apply.sh" ||
        { say "!! cannot copy feature-apply.sh to $FEAT (no room in /opt?) - nothing was undone."; exit 1; }
fi
touch "$FEAT/DISABLED" || { say "!! cannot write $FEAT/DISABLED (no room in /opt?) - nothing was undone, 11 stays as it is."; exit 1; }
if ! sh "$FEAT/feature-apply.sh"; then
    # keep the feature (marked DISABLED): the boot hook retries the undo at every
    # start, and running this uninstaller again finishes the job
    sync
    say "!! NOT everything could be undone - see the lines with !! above."
    say "!! The feature stays registered as DISABLED: the NAC retries the undo at every boot."
    exit 1
fi
rm -rf "$FEAT"
rm -f "$TMPD"/nacu11-track.log* "$TMPD"/nacu11-trk.* "$TMPD"/nacu11-trkp.log*
rm -f "$R/var/lib/mms/nacu_track.db" "$R/var/lib/mms/nacu_track.db-journal"      # what the media service keeps of our player, as of every phone
say "feature removed"

if [ -f "$ROOT/_framework/uninstall-framework.sh" ]; then
    sh "$ROOT/_framework/uninstall-framework.sh"
elif [ -z "$(ls -A "$BASE/features" 2>/dev/null)" ]; then
    rm -f "$R/etc/systemd/system/basic.target.wants/nac-unchained.service" "$R/etc/systemd/system/nac-unchained.service" "$BASE/boot-apply.sh"
    say "no NAC UNCHAINED feature left - framework removed"
fi
systemctl daemon-reload
sync

[ "$ASK" = 1 ] || exit 0
printf "[NAC UNCHAINED/11] Reboot the NAC now? [y/N] "
read -r a
case "$a" in [yY]*) say "rebooting..."; sync; reboot ;; esac
exit 0
