#!/bin/sh
# 14 Far map: puts its unit in place and its lines into the settings of feature 06; MAP=0 in ./config or a file DISABLED here takes
# both back. Run at every start by the framework, by hand after a change; --status only shows; --fits: can it be installed?
# No file of the firmware and no program of 06 is changed. In the config of 06: the six lines of map.lines, and in EXTRA the name
# of the picture the map program of 06 takes (ours). The lines of before are kept in ./before.lines.
# MARKER=1: the CarPlay service also loads libnacu14area.so (our part of the shared list of the framework, ./preload), which raises the
# marker of Yandex Navigator.
# Two cars: map.lines and numbers.default are for the Peugeot 508, map.ds7.lines and numbers.ds7 for the DS 7; CAR in ./config.
R=${NACU_ROOT:-}; T=${NACU_TMP:-/tmp}; D=$R/opt/nac-unchained/features/14-far-map; U=nacu14-view.service; S=$R/etc/systemd/system
UD=$S/$U; UW=$S/multi-user.target.wants/$U; D6=$R/opt/nac-unchained/features/06-aa-cluster-map; C6=$D6/config; B=$D/before.lines
W="--frame-file /tmp/nacu14-frame"; F=0; changed=0
P=$D/preload/oip-pi-dipo.service; LIB=/opt/nac-unchained/features/14-far-map/libnacu14area.so; SYNC=$R/opt/nac-unchained/preload-sync.sh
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
MARKER=0; grep -q '^MARKER=' "$D/config" 2>/dev/null || MARKER=$(sed -n 's/^MARKER=\([01]\).*$/\1/p' "$D/config.marker" 2>/dev/null)
v=$(sed -n 's/^MARKER=\([01]\)[[:space:]]*$/\1/p' "$D/config" 2>/dev/null | tail -n 1); [ -n "$v" ] && MARKER=$v
[ "$MAP" = 0 ] && MARKER=0
# whose numbers: ./car.now = the car the lines in 06 are for now (no such file: the 508)
WAS=$(cat "$D/car.now" 2>/dev/null); [ "$WAS" = ds7 ] || WAS=508
CAR=$(sed -n 's/^CAR=\([a-z0-9]*\)[[:space:]]*$/\1/p' "$D/config" 2>/dev/null | tail -n 1)
case "$CAR" in
    508|ds7) ;;
    *) case "$(cat "$D6/car-sizes" 2>/dev/null | tr -d '\r\n')" in
           '') CAR=$WAS; [ -f "$D/../17-ds7-screen/feature-apply.sh" ] && CAR=ds7 ;;      # 06 could not read them: as it was; 17 is only for a DS 7
           "window 344,343 popup 344,343 full 800,480") CAR=ds7 ;;
           *) CAR=508 ;;
       esac ;;
esac
if [ "$CAR" = ds7 ]; then LINES_=$D/map.ds7.lines; NUMB=$D/numbers.ds7; else LINES_=$D/map.lines; NUMB=$D/numbers.default; fi
if [ "$1" = --status ]; then
    if [ "$MAP" = 0 ]; then say "switched off"; elif ! six; then say "!! feature 06 is not installed: nothing to show"
    elif ours && cmp -s "$D/$U" "$UD" && [ -L "$UW" ]; then say "on, for the $([ "$WAS" = ds7 ] && echo "DS 7" || echo "Peugeot 508"): 06 takes our picture; $(grep '^CARPLAY_PICTURE=' "$C6")"
    else say "!! not in place: sh $D/feature-apply.sh"; fi
    if [ "$MARKER" != 1 ]; then say "marker of Yandex Navigator: left alone"; elif [ -f "$P" ] && grep -q libnacu14area "$S/oip-pi-dipo.service.d/zz-nacu-preload.conf" 2>/dev/null; then
        say "marker of Yandex Navigator: on; $(tail -n 1 "$T/nacu14-area.log" 2>/dev/null || echo "from the next start on")"; else say "!! marker of Yandex Navigator: not in place: sh $D/feature-apply.sh"; fi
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
        # what runs now stays until the next start: 06 takes its picture from it until then, without it the map would be gone
        rw; rm -f "${UW:?}" "${UD:?}" && say "unit removed; it runs on until the reboot" || fail "cannot remove the unit"
        systemctl daemon-reload 2>/dev/null; fi
else
    # the numbers: ours, until somebody changes them
    if [ ! -f "$D/numbers" ] || [ "$CAR" != "$WAS" ] || cmp -s "$D/numbers" "$D/numbers.was"; then cp "$NUMB" "$D/numbers" && cp "$NUMB" "$D/numbers.was" || fail "cannot write $D/numbers"; fi
    chmod 755 "$D/nacu14-view" 2>/dev/null; new=0
    if ! cmp -s "$D/$U" "$UD"; then
        rw; if cp "$D/$U" "$UD.new" && cmp -s "$D/$U" "$UD.new" && chmod 644 "$UD.new" && mv -f "$UD.new" "$UD"; then new=1; say "unit installed"; else rm -f "$UD.new"; fail "cannot write $UD"; fi
    fi
    if [ ! -L "$UW" ]; then rw; mkdir -p "${UW%/*}" && ln -s "../$U" "$UW" && new=1 || fail "cannot link $UW"; fi
    [ "$new" = 1 ] && systemctl daemon-reload 2>/dev/null
    if ! six; then say "feature 06 is not installed: nothing to show"
    elif [ "$F" = 0 ] && ! ours; then      # also after another base was chosen in 06: its lines are then the ones of before
        if keep && write6 "$LINES_" on; then say "the lines of the far map are in the settings of 06"; else fail "the settings of 06 were not changed"; fi
    elif [ "$F" = 0 ] && [ "$CAR" != "$WAS" ]; then      # ours already, but for the other car: the lines of before stay the ones that are kept
        if write6 "$LINES_" on; then say "the lines of the far map are those of the other car now"; else fail "the settings of 06 were not changed"; fi
    fi
    if [ "$F" = 0 ] && six && [ "$CAR" != "$WAS" ]; then echo "$CAR" > "$D/car.now.new" && mv -f "$D/car.now.new" "$D/car.now" && say "the numbers are for: $CAR" || fail "cannot write $D/car.now"; fi
    [ "$F" = 0 ] && [ "$new$changed" != 00 ] && systemctl --no-block restart $U 2>/dev/null
fi
# the marker of Yandex Navigator: our part of the list of libraries of the CarPlay service, there or not there
if [ "$MAP" = 1 ] && [ -f "$D/config" ] && ! grep -q '^MARKER=' "$D/config"; then cat "$D/config.marker" >> "$D/config" 2>/dev/null || fail "cannot add MARKER to $D/config"; fi      # a config of before
if [ "$MARKER" = 1 ]; then
    [ -f "$R$LIB" ] || fail "libnacu14area.so is not there"
    if [ "$(cat "$P" 2>/dev/null)" != "$LIB" ]; then mkdir -p "$D/preload" && echo "$LIB" > "$P" && say "the CarPlay service loads libnacu14area.so from the next start on" || fail "cannot write $P"; fi
elif [ -e "$P" ]; then rm -f "${P:?}"; rmdir "$D/preload" 2>/dev/null; say "the CarPlay service loads libnacu14area.so no more from the next start on"; fi
if [ -f "$SYNC" ]; then sh "$SYNC" > "$T/nacu14-preload.log" 2>&1 || fail "the list of libraries was not written: $T/nacu14-preload.log"; elif [ "$MARKER" = 1 ]; then fail "no $SYNC"; fi
if [ "$changed" = 1 ]; then sync; sh "$D6/feature-apply.sh" > "$T/nacu14-06.log" 2>&1 || fail "feature-apply.sh of 06 was not content: $T/nacu14-06.log"; say "it shows after a reboot"; fi
exit $F
