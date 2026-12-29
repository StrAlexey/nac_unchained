#!/bin/sh
# 14 Far map: puts its unit in place and its lines into the settings of feature 06; MAP=0 in ./config or a file DISABLED here takes
# both back. Run at every start by the framework, by hand after a change; --status only shows; --fits: can it be installed?
# No file of the firmware and no program of 06 is changed. In the config of 06: the six lines of map.lines, and in EXTRA the name
# of the picture the map program of 06 takes (ours). The lines of before are kept in ./before.lines.
R=${NACU_ROOT:-}; T=${NACU_TMP:-/tmp}; D=$R/opt/nac-unchained/features/14-far-map; U=nacu14-view.service; S=$R/etc/systemd/system
UD=$S/$U; UW=$S/multi-user.target.wants/$U; D6=$R/opt/nac-unchained/features/06-aa-cluster-map; C6=$D6/config; B=$D/before.lines
W="--frame-file /tmp/nacu14-frame"; F=0; changed=0
say() { echo "14-far-map: $*"; }
fail() { echo "14-far-map: !! $*"; F=1; }
six() { grep -q '^CONFIG_VERSION=3' "$C6" 2>/dev/null; }
ours() { grep -q "^EXTRA=.*$W" "$C6" 2>/dev/null; }            # the map program of 06 takes our picture
if [ "$1" = --fits ]; then
    six || { fail "feature 06 of release 2.0 or newer has to be installed first (06_AA_Proxy_Cluster_Map)"; exit 1; }
    exit 0
fi
MAP=1; v=$(sed -n 's/^MAP=\([01]\)[[:space:]]*$/\1/p' "$D/config" 2>/dev/null | tail -n 1); [ -n "$v" ] && MAP=$v
[ -e "$D/DISABLED" ] && MAP=0
if [ "$1" = --status ]; then
    if [ "$MAP" = 0 ]; then say "switched off"; elif ! six; then say "!! feature 06 is not installed: nothing to show"
    elif ours && cmp -s "$D/$U" "$UD" && [ -L "$UW" ]; then say "on: 06 takes our picture; $(grep '^CARPLAY_PICTURE=' "$C6")"
    else say "!! not in place: sh $D/feature-apply.sh"; fi
    say "running: $(pidof nacu14-view || echo no)"; [ -f "$T/nacu14-view.log" ] && tail -n 3 "$T/nacu14-view.log"
    exit 0
fi
rw() { mount -o remount,rw / 2>/dev/null; }
# the config of 06 anew: LINES (a file of NAME=VALUE; "NAME" alone: no such line) and our word in EXTRA added or taken out
write6() {      # write6 LINES on|off
    rm -f "$C6.nacu14"
    cp -p "$C6" "$C6.nacu14" && awk -v lines="$1" -v how="$2" -v w="$W" '
        BEGIN { while ((getline l < lines) > 0) { i = index(l, "="); n = i ? substr(l, 1, i - 1) : l; if (n == "") continue; k[++c] = n; new[n] = l; has[n] = i > 0 } }
        { sub(/\r$/, "") }
        { n = $0; i = index(n, "="); n = i ? substr(n, 1, i - 1) : "" }
        n in new { if (has[n] && !done[n]) print new[n]; done[n] = 1; next }
        n == "EXTRA" { v = substr($0, 7); q = substr(v, 1, 1)
            if (q == "\"" || q == "\047") { v = substr(v, 2); j = index(v, q); if (j) v = substr(v, 1, j - 1) } else sub(/[ \t;#].*$/, "", v)
            while ((j = index(v, w)) > 0) v = substr(v, 1, j - 1) substr(v, j + length(w))
            gsub(/^ +| +$/, "", v); if (how == "on") v = v == "" ? w : v " " w
            if (!ex) print "EXTRA=\"" v "\""; ex = 1; next }
        { print }
        END { for (i = 1; i <= c; i++) if (has[k[i]] && !done[k[i]]) print new[k[i]]; if (!ex && how == "on") print "EXTRA=\"" w "\"" }' "$C6" > "$C6.nacu14.t" &&
        [ -s "$C6.nacu14.t" ] && grep -q '^CONFIG_VERSION=3' "$C6.nacu14.t" && cat "$C6.nacu14.t" > "$C6.nacu14" && cmp -s "$C6.nacu14.t" "$C6.nacu14" && mv -f "$C6.nacu14" "$C6"
    w6=$?; rm -f "$C6.nacu14" "$C6.nacu14.t"; [ "$w6" = 0 ] && changed=1; return $w6
}
keep() {        # the six lines as they stand in the config of 06 now -> before.lines
    sed 's/=.*//' "$D/map.lines" | while read -r n; do l=$(tr -d '\r' < "$C6" | grep "^$n=" | tail -n 1); echo "${l:-$n}"; done > "$B.new" && [ -s "$B.new" ] || return 1
    # the lines of the earlier far maps of this fork (28.12) are nothing without their own program, which 06 of 2.1 has not: the base of the 508 instead
    if grep -qE '^CARPLAY_PICTURE="w=(1200 h=560|1280 h=592) inset_top=(80|174) ' "$B.new"; then cp "$D/base508.lines" "$B.new" && cmp -s "$D/base508.lines" "$B.new" || return 1; fi
    mv -f "$B.new" "$B"
}
if [ "$MAP" = 0 ]; then
    if ours; then
        if [ -s "$B" ] && write6 "$B" off; then say "the map of 06 as it was before"; else fail "cannot put the lines of before back into $C6"; fi
    fi
    if [ "$F" = 0 ] && { [ -e "$UD" ] || [ -L "$UW" ]; }; then
        rw; systemctl stop $U 2>/dev/null
        rm -f "${UW:?}" "${UD:?}" && say "unit removed" || fail "cannot remove the unit"
        rm -f "$T/nacu14-frame"; systemctl daemon-reload 2>/dev/null; fi
else
    # the numbers: ours, until somebody changes them
    if [ ! -f "$D/numbers" ] || cmp -s "$D/numbers" "$D/numbers.was"; then cp "$D/numbers.default" "$D/numbers" && cp "$D/numbers.default" "$D/numbers.was" || fail "cannot write $D/numbers"; fi
    chmod 755 "$D/nacu14-view" 2>/dev/null; new=0
    if ! cmp -s "$D/$U" "$UD"; then
        rw; if cp "$D/$U" "$UD.new" && cmp -s "$D/$U" "$UD.new" && chmod 644 "$UD.new" && mv -f "$UD.new" "$UD"; then new=1; say "unit installed"; else rm -f "$UD.new"; fail "cannot write $UD"; fi
    fi
    if [ ! -L "$UW" ]; then rw; mkdir -p "${UW%/*}" && ln -s "../$U" "$UW" && new=1 || fail "cannot link $UW"; fi
    [ "$new" = 1 ] && systemctl daemon-reload 2>/dev/null
    if ! six; then say "feature 06 is not installed: nothing to show"
    elif [ "$F" = 0 ] && ! ours; then      # also after another base was chosen in 06: its lines are then the ones of before
        if keep && write6 "$D/map.lines" on; then say "the lines of the far map are in the settings of 06"; else fail "the settings of 06 were not changed"; fi
    fi
    [ "$F" = 0 ] && [ "$new$changed" != 00 ] && systemctl --no-block restart $U 2>/dev/null
fi
if [ "$changed" = 1 ]; then sync; sh "$D6/feature-apply.sh" > "$T/nacu14-06.log" 2>&1 || fail "feature-apply.sh of 06 was not content: $T/nacu14-06.log"; say "it shows after a reboot"; fi
exit $F
