#!/bin/sh
# ============================================================================
# NAC UNCHAINED - 12 CarPlay cover - uninstaller
# Run as root ON THE NAC:   sh 12_CarPlay_Cover/uninstall.sh [--no-reboot]
# Undoes only this feature, at the same small scale it was applied:
# our bytes at our 2 places.
# Other NAC UNCHAINED features keep working. The shared framework goes too only
# when no feature is left.
# Needs a reboot at the end (--no-reboot: do not ask, used by uninstall-all.sh).
# Check afterwards (read-only): sh 12_CarPlay_Cover/check-clean.sh
# NACU_ROOT is only for tests on a PC (empty on the NAC).
# ============================================================================
R=${NACU_ROOT:-}
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/.." && pwd)
BASE=$R/opt/nac-unchained
FEAT=$BASE/features/12-carplay-cover
ASK=1; [ "$1" = "--no-reboot" ] && ASK=0
say() { echo "[NAC UNCHAINED/12] $*"; }

[ -n "$R" ] || [ "$(id -u)" = 0 ] || { echo "run as root" >&2; exit 1; }
# from here on it writes: a dropped telnet or SSH link must not cut it in the middle (_framework/hold.sh)
nacu_show() { :; }
if [ -f "$ROOT/_framework/hold.sh" ]; then . "$ROOT/_framework/hold.sh"; nacu_hold 12-uninstall; fi
mount -o remount,rw /

# a damaged installation (no feature-apply.sh there): undo with the one from this folder
# (whole or not at all; without DISABLED it would apply the feature again instead of undoing it)
if [ ! -f "$FEAT/feature-apply.sh" ]; then
    mkdir -p "$FEAT" && cp "$HERE/payload/feature-apply.sh" "$FEAT/new" && sed -i 's/\r$//' "$FEAT/new" &&
        sed 's/\r$//' "$HERE/payload/feature-apply.sh" | cmp -s - "$FEAT/new" && mv -f "$FEAT/new" "$FEAT/feature-apply.sh" ||
        { rm -f "${FEAT:?}/new"; rmdir "$FEAT" 2>/dev/null
          say "!! cannot copy feature-apply.sh to $FEAT (no room in /opt?) - nothing was undone, 12 stays as it is."; exit 1; }
fi
touch "$FEAT/DISABLED" || { say "!! cannot write $FEAT/DISABLED (no room in /opt?) - nothing was undone, 12 stays as it is."; exit 1; }
sh "$FEAT/feature-apply.sh"; rc=$?
sh "$FEAT/feature-apply.sh" --status
if [ "$rc" != 0 ]; then
    # keep the feature (marked DISABLED): the boot hook retries the undo at every
    # start, and running this uninstaller again finishes the job
    systemctl daemon-reload
    sync
    say "!! NOT everything could be undone - see the lines with !! above."
    say "!! The feature stays registered as DISABLED: the NAC retries the undo at every boot."
    say "!! Send this whole output; run this uninstaller again to finish."
    exit 1
fi
rm -rf "$FEAT"
say "feature removed (emergency copies of the stock files kept in $BASE/backup/12-carplay-cover)"

if [ -f "$ROOT/_framework/uninstall-framework.sh" ]; then
    sh "$ROOT/_framework/uninstall-framework.sh"
elif [ -z "$(ls -A "$BASE/features" 2>/dev/null)" ]; then
    rm -f "$R/etc/systemd/system/basic.target.wants/nac-unchained.service" "$R/etc/systemd/system/nac-unchained.service" "$BASE/boot-apply.sh"
    say "no NAC UNCHAINED feature left - framework removed"
fi
systemctl daemon-reload
sync
say "the covers are stock again after the reboot"

nacu_show
[ "$ASK" = 1 ] || exit 0
printf "[NAC UNCHAINED/12] Reboot the NAC now? [y/N] "
read -r a
# over telnet the answer may arrive as "y" + carriage return: anything that starts with y counts
case "$a" in [yY]*) say "rebooting..."; sync; reboot ;; esac
exit 0
