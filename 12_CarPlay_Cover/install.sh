#!/bin/sh
# ============================================================================
# NAC UNCHAINED - 12 CarPlay cover - installer (version 1)
# Run as root ON THE NAC, from the copied NAC_UNCHAINED folder:
#     sh 12_CarPlay_Cover/install.sh [--reset] [--no-reboot]
# Safe to run again.
# Independent of every other NAC UNCHAINED feature. It changes other files than
# feature 10 (CarPlay track text on the cluster), so the two work together,
# installed in any order; the cover on the cluster needs both. Feature 06 must be
# version 13 or later: an older one does not know the changed libiap.so and takes
# its CarPlay manoeuvres away (said at the end, if such a 06 is there). Two places in two
# files (ExportProtocol, libiap.so), each with its own switch in config.
# Shows the firmware and asks before anything is written (_framework/fw-detect.sh),
# and refuses when a place to patch is not the known one.
# Keeps your edited config in /opt/nac-unchained/features/12-carplay-cover
# unless you pass --reset.
# Needs a reboot at the end (--no-reboot: do not ask, used by install-all.sh).
# NACU_ROOT is only for tests on a PC (empty on the NAC).
# ============================================================================
R=${NACU_ROOT:-}
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/.." && pwd)
FEAT=$R/opt/nac-unchained/features/12-carplay-cover
RESET=0; ASK=1
for a in "$@"; do
    case "$a" in
        --reset) RESET=1 ;;
        --no-reboot) ASK=0 ;;
    esac
done

say() { echo "[NAC UNCHAINED/12] $*"; }
die() { echo "[NAC UNCHAINED/12] ERROR: $*" >&2; exit 1; }

[ -n "$R" ] || [ "$(id -u)" = 0 ] || die "run as root"
[ -f "$HERE/payload/feature-apply.sh" ] || die "payload/ not found next to install.sh"
[ -f "$ROOT/_framework/install-framework.sh" ] || die "_framework/ not found - copy the whole NAC_UNCHAINED folder"
[ -f "$R/usr/bin/ExportProtocol" ] || die "ExportProtocol is not on this NAC"
[ -f "$R/usr/lib/libiap.so" ] || die "libiap.so is not on this NAC"

# which firmware this NAC runs: shown, and the yes asked (run by install-all.sh: only checked against
# the version that got the yes there) - _framework/fw-detect.sh. Nothing is written before this.
[ -f "$ROOT/_framework/fw-detect.sh" ] || die "_framework/fw-detect.sh not found - copy the whole current NAC_UNCHAINED folder"
. "$ROOT/_framework/fw-detect.sh"
fw_confirm 12 "$ROOT" 12 || exit 1

# before anything is written: is every place to patch the known one?
sh "$HERE/payload/feature-apply.sh" --check || die "nothing was changed: the places to patch are not the known 44.07.33.32 or 44.06.44.22 ones (other firmware, or another change there)"

# from here on it writes: a dropped telnet or SSH link must not cut it in the middle (_framework/hold.sh)
nacu_show() { :; }
if [ -f "$ROOT/_framework/hold.sh" ]; then . "$ROOT/_framework/hold.sh"; nacu_hold 12-install; fi
sh "$ROOT/_framework/install-framework.sh" || die "framework install failed"

mkdir -p "$FEAT" || die "cannot make $FEAT"
for f in "$HERE"/payload/*; do
    n=$(basename "$f")
    if [ "$n" = config ] && [ -f "$FEAT/config" ] && [ "$RESET" = 0 ]; then
        if grep -q '^CONFIG_VERSION=1' "$FEAT/config"; then
            say "keeping your existing $FEAT/config (use --reset to overwrite)"; continue
        fi
        say "your $FEAT/config is from another version - replacing it"
    fi
    # into a file next to it, then swapped in: half a script must never run at the next boot
    # (compared: the NAC's sed does not report a write that failed on a full disk)
    to=${FEAT:?}/$n
    cp "$f" "$to.new" && sed -i 's/\r$//' "$to.new" && sed 's/\r$//' "$f" | cmp -s - "$to.new" && mv -f "$to.new" "$to" ||
        { rm -f "$to.new"; die "cannot copy $n (no room in /opt?)"; }
done
chmod 755 "$FEAT" "$FEAT/feature-apply.sh"
rm -f "$FEAT/DISABLED"
say "feature files copied to $FEAT"

sh "$FEAT/feature-apply.sh"; rc=$?
sync
sh "$FEAT/feature-apply.sh" --status

if [ "$rc" != 0 ]; then
    say "!! NOT INSTALLED COMPLETELY - see the lines with !! above."
    say "!! What failed was left as it was; a reboot does not help it."
    say "!! Send this whole output. Undo the rest: sh 12_CarPlay_Cover/uninstall.sh"
    exit 1
fi
# a 06 from before its version 13 checks the whole libiap.so and does not know the byte changed here
F06=$R/opt/nac-unchained/features/06-aa-cluster-map
if [ -f "$F06/feature-apply.sh" ] && [ ! -e "$F06/DISABLED" ] && grep -q '^IAP_MD5S=' "$F06/feature-apply.sh" &&
   ! grep -q '^iap_md5()' "$F06/feature-apply.sh" && sh "$FEAT/feature-apply.sh" --status | grep -q 'libiap.so.*: patched'; then
    say "NOTE: the installed feature 06 is an older one: it does not know the changed libiap.so, and the CarPlay"
    say "NOTE: manoeuvres on the cluster would be gone after the reboot. Install 06 from this folder too, before the reboot:"
    say "NOTE:     sh 06_AA_Proxy_Cluster_Map/install.sh"
fi
say "done. A REBOOT is needed: the cluster export service and the player load them at start-up."
say "after the reboot: change a track in CarPlay (another album) and look at the cluster and at the Music screen"
say "undo: sh 12_CarPlay_Cover/uninstall.sh"
nacu_show
[ "$ASK" = 1 ] || exit 0
printf "[NAC UNCHAINED/12] Reboot the NAC now? [y/N] "
read -r a
# over telnet the answer may arrive as "y" + carriage return: anything that starts with y counts
case "$a" in [yY]*) say "rebooting..."; sync; reboot ;; esac
exit 0
