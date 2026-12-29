#!/bin/sh
# 15 All themes: makes the two copies and puts the unit in place; ALL_THEMES=0 in ./config or a file DISABLED here takes both away
# again. Run at every start by the framework, by hand after a change; --status only shows; --fits: can it be installed?
. "${0%/*}/libs.sh"; U=nacu15-themes.service; W=$R/etc/systemd/system; UD=$W/$U; UW=$W/focussed.target.wants/$U; F=0
say() { echo "15-all-themes: $*"; }
fail() { echo "15-all-themes: !! $*"; F=1; }
if [ "$1" = --fits ]; then
    known || { fail "the interface or the settings library is not the one of firmware 44.06.44.22"; exit 1; }
    [ -f "$D9/apply.sh" ] || { fail "feature 09 has to be installed first (09_Themes_Menus): themes 7 and 8 come from it"; exit 1; }
    [ -d "${UW%/*}" ] || { fail "${UW%/*} is not on this NAC"; exit 1; }
    exit 0
fi
if [ "$1" = --status ]; then
    if ! switch; then say "switched off"; elif [ ! -f "$D9/apply.sh" ]; then say "!! feature 09 is not installed: nothing to show"
    elif copies && cmp -s "$D/$U" "$UD" && [ -L "$UW" ]; then say "on"; else say "!! not in place: sh $D/feature-apply.sh"; fi
    if there; then say "running now: all 8 themes"; else say "running now: only the coded themes"; fi
    [ -f "$T/nacu15-themes.log" ] && tail -n 2 "$T/nacu15-themes.log"; exit 0
fi
rw() { mount -o remount,rw / 2>/dev/null; }
patch() {       # patch LIBRARY COPY MD5, the changes from the standard input: OFFSET BYTES. The library may be our copy already
    mkdir -p "$D/all" && cp "$1" "$2.new" || return 1
    while read -r o b; do printf "$b" | dd bs=1 seek="$o" 1<>"$2.new" 2>/dev/null || return 1; done
    [ "$(md5 "$2.new")" = "$3" ] && chmod 755 "$2.new" && mv -f "$2.new" "$2"
}
# what the old 09 of this fork had for the same, when the author's 09 stands in its place now
if [ -f "$D9/allthemes.sh" ] && [ -f "$D9/apply.sh" ] && ! grep -q ALLCOPY "$D9/apply.sh"; then
    rw; rm -rf "${D9:?}/all" "${D9:?}/allthemes.sh"; grep -q '^ALL_THEMES=' "$D9/config" 2>/dev/null && rm -f "${D9:?}/config"; say "leftovers of the old 09 removed"
fi
if switch; then
    if ! copies; then rw
        if known && patch "$M" "$MC" $M1 <<'X' && patch "$S" "$SC" $S1 <<'Y'
324824 \000\000\240\341
325200 \233\000\000\352
X
81416 \346\377\377\352
76252 \000\000\240\341
76404 \065\001\000\352
75436 \067\002\000\352
77648 \010\340\205\340\020\340\336\345\000\000\136\343\010\060\240\341\010\000\000\032\000\060\240\343\001\060\203\342\003\340\205\340\020\340\336\345\000\000\136\343\002\000\000\032\010\000\123\343\370\377\377\272\001\060
77702 \240\343\004\060\315\345\271\376\377\352\001\200\107\342\007\000\130\343\004\000\000\212\007\200\204\340\020\200\330\345\000\000\130\343\001\160\240\003\001\000\000\012\000\200\165\342\005\160\270\340\275\375\377\352
Y
        then sync; say "copies of the two libraries made"
        else rm -rf "${D:?}/all"; fail "cannot make the copies of the libraries (another firmware, or no room in /opt)"; fi
    fi
    if [ "$F" = 0 ] && ! cmp -s "$D/$U" "$UD"; then
        rw; if cp "$D/$U" "$UD.new" && cmp -s "$D/$U" "$UD.new" && chmod 644 "$UD.new" && mv -f "$UD.new" "$UD"; then systemctl daemon-reload 2>/dev/null; say "unit installed"; else rm -f "$UD.new"; fail "cannot write $UD"; fi
    fi
    if [ "$F" = 0 ] && [ ! -L "$UW" ]; then rw; ln -s "../$U" "$UW" && systemctl daemon-reload 2>/dev/null || fail "cannot link $UW"; fi
    [ -f "$D9/apply.sh" ] || say "feature 09 is not installed: nothing to show"
elif [ -e "$UD" ] || [ -L "$UW" ] || [ -d "$D/all" ]; then
    rw; rm -f "${UW:?}" "${UD:?}" && rm -rf "${D:?}/all" && systemctl daemon-reload 2>/dev/null
    if [ -e "$UD" ] || [ -L "$UW" ]; then fail "cannot remove the unit"; else say "switched off: only the coded themes from the next start"; fi
fi
exit $F
