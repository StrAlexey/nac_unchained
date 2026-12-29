#!/bin/sh
# 13 Status chip: our marked block in the file of the left side panel (a file DISABLED here: the block goes out, the file is
# byte for byte as before). Run at every start by the framework; --status only shows; --fits: is this the right NAC?
# on | off: the switch SHOW=1 / SHOW=0 in the config beside this file; it acts at once, no reboot
R=${NACU_ROOT:-}; ID=13-status-chip; D=$R/opt/nac-unchained/features/$ID; HERE=$(cd "$(dirname "$0")" && pwd); M=$R/mnt/mmc_ovip
P=$M/media/datastore/ui/HMIApplications/UIFramework/UIFwkApplications/HMIInternalApplication/qml/StatusBar/LWHDScreenUILogicZ5.qml
B=">>> NACU $ID"; E="<<< NACU $ID"
say() { echo "$ID: $*"; }
fail() { echo "$ID: !! $*"; exit 1; }
has() { grep -qF "$B" "$P"; }
whole() { awk -v b="$B" -v e="$E" 'index($0, b) { if (p) x = 1; p = 1; n++ } index($0, e) { if (!p) x = 1; p = 0 } END { exit (p || x || n != 1) }' "$P"; }
out() { awk -v b="$B" -v e="$E" 'index($0, b) { s = 1 } !s { print } s && index($0, e) { s = 0 }' "$P"; }
block() { awk -v b="$B" -v e="$E" 'index($0, b) { p = 1 } p { print } p && index($0, e) { p = 0 }' "$P"; }
# right before the last line that is a closing bracket alone: the end of the panel's root element
into() { out | awk -v f="$HERE/chip-block.qml" '{ l[NR] = $0; if ($0 ~ /^}[ \t\r]*$/) z = NR } END { for (i = 1; i <= NR; i++) { if (i == z) while ((getline q < f) > 0) print q; print l[i] } }'; }
if [ "$1" = --fits ]; then
    [ -f "$P" ] || fail "no $P"
    grep -q '^[[:space:]]*id: idLWHDScreenUILogicZ5[[:space:]]*$' "$P" && grep -q '^}[[:space:]]*$' "$P" || fail "the left side panel is not as known"
    # awk gives every line a line end, and the undo must be byte for byte: a file without the last one is refused
    has || out | cmp -s - "$P" || fail "the file of the left side panel has another form than known"
    exit 0
fi
if [ "$1" = on ] || [ "$1" = off ]; then
    [ "$1" = on ] && v=1 || v=0
    c=${D:?}/config; [ -f "$c" ] || fail "no $c"
    mount -o remount,rw / 2>/dev/null
    { grep -v '^[[:space:]]*SHOW=' "$c"; echo "SHOW=$v"; } > "$c.new" && grep -q "^SHOW=$v\$" "$c.new" && mv -f "$c.new" "$c" || { rm -f "${c:?}.new"; fail "cannot write $c"; }
    sync; say "the square is switched $1"; exit 0
fi
[ -f "$P" ] || { say "the panel's file is not there (is /mnt/mmc_ovip mounted?)"; exit 0; }
same() { [ "$(block | md5sum)" = "$(md5sum < "$HERE/chip-block.qml")" ]; }
if [ "$1" = --status ]; then
    [ -e "$D/DISABLED" ] && say "switched off (DISABLED)"
    if grep -q '^[[:space:]]*SHOW=0' "$D/config" 2>/dev/null; then say "the square is switched off (SHOW=0)"; else say "the square is switched on (SHOW=1)"; fi
    if ! has; then say "our block is not in the left side panel"; elif same; then say "our block is in the left side panel"; else say "!! an older or damaged block is in the left side panel"; fi
    grep -qF 'NACU 03-fullscreen' "$P" || say "note: feature 03 is not in the panel - without it the square is never shown"
    exit 0
fi
put() {      # COMMAND: what it prints becomes the file, whole or not at all
    ro=$(awk '$2 == "/mnt/mmc_ovip" { n = split($4, o, ","); for (i = 1; i <= n; i++) if (o[i] == "ro") print 1 }' /proc/mounts 2>/dev/null)
    [ -n "$ro" ] && mount -o remount,rw /mnt/mmc_ovip 2>/dev/null
    n=${P:?}.nacu13; ok=1
    if cp -p "$P" "$n" && "$1" > "$n" && [ -s "$n" ] && "$1" | cmp -s - "$n" && sync && mv -f "$n" "$P"; then sync; else rm -f "${P:?}.nacu13"; ok=0; fi
    [ -n "$ro" ] && mount -o remount,ro /mnt/mmc_ovip 2>/dev/null
    [ "$ok" = 1 ]
}
if has; then whole || fail "our block has lost a mark - the file is left as it is"; fi
if [ -e "$D/DISABLED" ]; then has || exit 0; put out || fail "cannot take the block out"; say "block removed (gone from the screen after a reboot)"; exit 0; fi
has && same && exit 0
into | grep -qF "$E" || fail "the place for the block was not found"
put into || fail "cannot write the block"
say "block added (shown after a reboot)"
exit 0
