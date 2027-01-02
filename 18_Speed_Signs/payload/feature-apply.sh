#!/bin/sh
# 18 Speed signs: puts its unit in place and the name of its picture into EXTRA in the settings of feature 06; a file
# DISABLED here takes both back. SHOW=0 in ./config is for the program alone: the map goes on through it, without signs.
# Run at every start by the framework, by hand after a change; --status only shows; --fits: can it be installed? No file of the firmware and no program of 06 or 14 is changed.
R=${NACU_ROOT:-}; T=${NACU_TMP:-/tmp}; D=$R/opt/nac-unchained/features/18-speed-signs; U=nacu18-signs.service; S=$R/etc/systemd/system
UD=$S/$U; UW=$S/multi-user.target.wants/$U; D6=$R/opt/nac-unchained/features/06-aa-cluster-map; C6=$D6/config
W="--frame-file /tmp/nacu18-frame"; F=0; changed=0
say() { echo "18-speed-signs: $*"; }
fail() { echo "18-speed-signs: !! $*"; F=1; }
six() { grep -q '^CONFIG_VERSION=3' "$C6" 2>/dev/null; }
word() { grep -q "^EXTRA=.*$W" "$C6" 2>/dev/null; }
last() { word && ! grep -q "^EXTRA=.*$W.*--frame-file" "$C6"; }          # the map program of 06 takes the last picture it is told
free_kb() { df -Pk "$1" 2>/dev/null | awk 'NR == 2 { print $4 }'; }
if [ "$1" = --fits ]; then
    six || { fail "feature 06 of release 2.0 or newer has to be installed first (06_AA_Proxy_Cluster_Map)"; exit 1; }
    H=$(cd "$(dirname "$0")" && pwd); need=$(cat "$H"/* "$H"/../bin/* 2>/dev/null | wc -c); need=$((need / 1024)); have=$(cat "$D/signs.base" 2>/dev/null | wc -c); P=$R/opt; [ -d "$P" ] || P=$R/; room=$(free_kb "$P")
    # the new base is written beside the old one, and 20 MB stay free for everything else
    case "$room" in ''|*[!0-9]*) fail "cannot tell how much room is left in /opt"; exit 1 ;; esac
    [ "$room" -ge $((need + 20480)) ] || { fail "not enough room in /opt: $((room / 1024)) MB free, $((need / 1024 + 21)) MB needed (20 of them stay free)"; exit 1; }
    say "room in /opt: $((room / 1024)) MB free, this takes $(((need - have / 1024) / 1024 + 1)) MB"
    exit 0
fi
ON=1; [ -e "$D/DISABLED" ] && ON=0
if [ "$1" = --status ]; then
    if [ "$ON" = 0 ]; then say "switched off"; elif ! six; then say "!! feature 06 is not installed: nothing to show"
    elif last && cmp -s "$D/$U" "$UD" && [ -L "$UW" ]; then say "on: 06 takes our picture; $("$D/nacu18-signs" --check "$D/signs.base" 2>/dev/null || echo "!! the base of signs cannot be read")"
    else say "!! not in place: sh $D/feature-apply.sh"; fi
    [ "$ON" = 1 ] && grep -q '^SHOW=0' "$D/config" 2>/dev/null && say "SHOW=0: the map goes on without signs"
    say "running: $(pidof nacu18-signs || echo no)"; [ -f "$T/nacu18-signs.log" ] && tail -n 3 "$T/nacu18-signs.log"
    exit 0
fi
rw() { mount -o remount,rw / 2>/dev/null; }
write6() {      # write6 on|off: our word at the end of EXTRA, or nowhere; every other line stays as it is
    rm -f "$C6.nacu18" "$C6.nacu18.t"
    cp -p "$C6" "$C6.nacu18" && awk -v how="$1" -v w="$W" '
        { l = $0; sub(/\r$/, "", l) }
        l ~ /^EXTRA=/ { v = substr(l, 7); q = substr(v, 1, 1)
            if (q == "\"" || q == "\047") { v = substr(v, 2); j = index(v, q); if (j) v = substr(v, 1, j - 1) } else sub(/[ \t;#].*$/, "", v)
            while ((j = index(v, w)) > 0) v = substr(v, 1, j - 1) substr(v, j + length(w))
            gsub(/  +/, " ", v); gsub(/^ +| +$/, "", v); if (how == "on") v = v == "" ? w : v " " w
            if (!ex) print "EXTRA=\"" v "\""; ex = 1; next }
        { print }
        END { if (!ex && how == "on") print "EXTRA=\"" w "\"" }' "$C6" > "$C6.nacu18.t" &&
        [ -s "$C6.nacu18.t" ] && grep -q '^CONFIG_VERSION=3' "$C6.nacu18.t" && cat "$C6.nacu18.t" > "$C6.nacu18" && cmp -s "$C6.nacu18.t" "$C6.nacu18" && mv -f "$C6.nacu18" "$C6"
    w6=$?; rm -f "$C6.nacu18" "$C6.nacu18.t"; [ "$w6" = 0 ] && changed=1; return $w6
}
if [ "$ON" = 0 ]; then
    if word; then if write6 off; then say "06 takes the picture of before again"; else fail "cannot take our word out of $C6"; fi; fi
    if [ "$F" = 0 ] && { [ -e "$UD" ] || [ -L "$UW" ]; }; then
        # what runs now stays until the next start: 06 takes its picture from it until then, without it the map would be gone
        rw; rm -f "${UW:?}" "${UD:?}" && say "unit removed; until the reboot the map goes on without signs" || fail "cannot remove the unit"
        systemctl daemon-reload 2>/dev/null; fi
else
    chmod 755 "$D/nacu18-signs" 2>/dev/null; new=0
    if ! "$D/nacu18-signs" --check "$D/signs.base" > /dev/null 2>&1; then
        # without a base there is nothing to show: 06 keeps its own picture, nothing stands in between
        fail "the program or its base of signs does not work here - the map stays as it was"
        word && { write6 off && say "06 takes the picture of before again"; }
    else
        if ! cmp -s "$D/$U" "$UD"; then
            rw; if cp "$D/$U" "$UD.new" && cmp -s "$D/$U" "$UD.new" && chmod 644 "$UD.new" && mv -f "$UD.new" "$UD"; then new=1; say "unit installed"; else rm -f "$UD.new"; fail "cannot write $UD"; fi
        fi
        if [ ! -L "$UW" ]; then rw; mkdir -p "${UW%/*}" && ln -s "../$U" "$UW" && new=1 || fail "cannot link $UW"; fi
        [ "$new" = 1 ] && systemctl daemon-reload 2>/dev/null
        if ! six; then say "feature 06 is not installed: nothing to show"
        elif [ "$F" = 0 ] && ! last; then
            if write6 on; then say "06 takes our picture from now on"; else fail "the settings of 06 were not changed"; fi
        fi
        [ "$F" = 0 ] && [ "$new$changed" != 00 ] && systemctl --no-block restart $U 2>/dev/null
    fi
fi
if [ "$changed" = 1 ]; then sync; sh "$D6/feature-apply.sh" > "$T/nacu18-06.log" 2>&1 || fail "feature-apply.sh of 06 was not content: $T/nacu18-06.log"; say "it shows after a reboot"; fi
exit $F
