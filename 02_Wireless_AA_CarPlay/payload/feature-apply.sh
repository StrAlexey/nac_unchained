#!/bin/sh
# ============================================================================
# NAC UNCHAINED - 02 Wireless Android Auto / CarPlay - feature-apply.sh (version 9, 26.12:
# CP_STALL_WAIT=1 in the config: libnacu02ka.so in the CarPlay service, which then waits longer
# for an iPhone that does not answer; version 8, 26.12:
# the track of a wireless CarPlay session, CP_TRACK=1 in the config: one more library of ours
# for the CarPlay service, libnacu02trk.so, on firmware 44.06.44.22; version 7, 23.12:
# the CarPlay service of firmware 44.07.05.22 and 44.02.16.52 is known too;
# version 6, 22.12: our files in /etc whole or not at all on a full disk, a config edited on
# Windows; version 5, 18.12: the CarPlay service of firmware 44.06.44.22 is known
# too - the same code at the same places for both libraries; version 4,
# 14.12: --status shows the CarPlay watcher and its four firewall rules for the
# hotspot; switching wireless CarPlay off takes them out too (the watcher's
# --clean, version 7 of it); version 3,
# 04.12: wireless CarPlay - CARPLAY=1 in the config: our two libraries for the
# media service and the CarPlay service, their switch files in /tmp and the
# CarPlay watcher; version 2, 22.11:
# switching off on a NAC without the framework - an uninstall when nothing is
# installed - is no failure any more; version 1, 21.11)
# Idempotent. Run by install.sh and at every boot by nac-unchained.service.
#     sh feature-apply.sh            apply / undo
#     sh feature-apply.sh --status   only report, change nothing
#  - normal:   makes sure our parts are there:
#                preload/oip-pi-androidauto.service (in this folder): our part
#                  of the shared LD_PRELOAD list - the Android Auto service
#                  loads the transport (libnacu02wl.so). The framework's
#                  preload-sync.sh writes the one drop-in with every feature's
#                  part (oip-pi-androidauto.service.d/zz-nacu-preload.conf)
#                /etc/systemd/system/nacu-wireless-aa.service
#                  + its link in multi-user.target.wants: the watcher
#                  (wireless-aa-run.sh), which also keeps our two firewall
#                  rules while it runs
#              with CARPLAY=1 in ./config (the default) and the CarPlay service
#              of firmware 44.07.33.32, 44.07.05.22, 44.06.44.22 or 44.02.16.52 (the md5 of conn_DigitalIPodOut):
#                preload/mms.service (libnacu02cpw.so) and
#                preload/oip-pi-dipo.service (libnacu02dipo.so): our parts of
#                  the shared LD_PRELOAD lists of the media and CarPlay services
#                /tmp/nacu02-cpw.conf and /tmp/nacu02-dipo.conf: their switch
#                  files (made when missing; an existing one is kept)
#                /etc/systemd/system/nacu-wireless-cp.service + its link: the
#                  CarPlay watcher (wireless-cp-run.sh), which also keeps our
#                  four firewall rules for wireless CarPlay while the hotspot is up
#              with CARPLAY=0: nothing of ours near those two services, and
#                the CarPlay watcher's firewall rules out
#  - DISABLED: a file named DISABLED in this folder -> stops the watchers, takes
#              our firewall rules out (the two of Android Auto, the four of
#              wireless CarPlay), removes the units, their links and our parts
#              (a folder only if this feature made it and it is empty).
# Independence: no stock or other feature's file is changed; only files with
# our own names are added and removed; the shared drop-in is written only by
# the framework, from the parts of all features. The stock firewall files are
# not touched: the watchers add their rules themselves while they run.
# The transport gets into the Android Auto service when that service starts:
# a reboot.
# Exit code: 0 when everything asked for is done, 1 otherwise (lines with !!).
# NACU_ROOT is only for tests on a PC (empty on the NAC).
# ============================================================================
R=${NACU_ROOT:-}
ID=02-wireless-aa
D=$R/opt/nac-unchained/features/$ID
SYSD=$R/etc/systemd/system
DROPDIR=$SYSD/oip-pi-androidauto.service.d
PART=$D/preload/oip-pi-androidauto.service
WLLIB=/opt/nac-unchained/features/$ID/libnacu02wl.so    # as the Android Auto service sees it
SYNC=$R/opt/nac-unchained/preload-sync.sh
SHARED=$DROPDIR/zz-nacu-preload.conf
UNIT=nacu-wireless-aa.service
UNIT_DST=$SYSD/$UNIT
WANTSDIR=$SYSD/multi-user.target.wants
UNIT_WANTS=$WANTSDIR/$UNIT
MADE_WANTS=$D/made-wants-dir       # this feature made multi-user.target.wants (the stock NAC has it)
LINK=$R/tmp/nacu02-link
# wireless CarPlay (version 3)
PART_MMS=$D/preload/mms.service
PART_DIPO=$D/preload/oip-pi-dipo.service
CPWLIB=/opt/nac-unchained/features/$ID/libnacu02cpw.so      # as the media service sees it
DIPOLIB=/opt/nac-unchained/features/$ID/libnacu02dipo.so    # as the CarPlay service sees it
CPUNIT=nacu-wireless-cp.service
CPUNIT_DST=$SYSD/$CPUNIT
CPUNIT_WANTS=$WANTSDIR/$CPUNIT
TRKLIB=/opt/nac-unchained/features/$ID/libnacu02trk.so      # the track of a wireless session, in the CarPlay service (version 8)
KALIB=/opt/nac-unchained/features/$ID/libnacu02ka.so        # the longer wait for a silent iPhone, in the CarPlay service (version 9)
DIPO_EXE=$R/usr/bin/conn_DigitalIPodOut
# the CarPlay service of firmware 44.07.33.32, 44.06.44.22, 44.07.05.22 and 44.02.16.52, in this order (only prelink differs: every function
# and every place libnacu02dipo.so checks are the same) - libnacu02dipo.so knows only these
DIPO_MD5S="d6975431a5e5b083155073e1118a7591 6b0b701fde62fcaa1dac4c864159ccf5 c929341fdd76a33d475e71c73314ee20 4324b7fdb0b9d615230b95c9af191a75"
CPW_SWITCH=$R/tmp/nacu02-cpw.conf
DIPO_SWITCH=$R/tmp/nacu02-dipo.conf
CARPLAY=1
CP_TRACK=1
CP_STALL_WAIT=1
changed=0; FAILS=0

say() { echo "$ID: $*"; }
fail() { echo "$ID: !! $*"; FAILS=$((FAILS + 1)); }
rw() { [ "$changed" = 1 ] || mount -o remount,rw / 2>/dev/null; changed=1; }
present() { if [ -e "$1" ] || [ -L "$1" ]; then echo present; else echo absent; fi; }
put() {   # put <source> <target> <mode>: whole or not at all - a new file next to it, compared, then swapped in
    cmp -s "$1" "$2" 2>/dev/null && return 0
    rw; pu_n=$2.nacu02-new
    if cp "$1" "$pu_n" 2>/dev/null && cmp -s "$1" "$pu_n" && chmod "$3" "$pu_n" && mv -f "$pu_n" "$2"; then say "installed $2"
    else rm -f "$pu_n"; fail "cannot install $2"; fi
}
part_on() {    # our part of the shared LD_PRELOAD list of the Android Auto service
    [ -f "$PART" ] && [ "$(cat "$PART")" = "$WLLIB" ] && return 0
    if mkdir -p "$D/preload" && echo "$WLLIB" > "$PART"; then say "our part of the shared LD_PRELOAD list: $PART"
    else fail "cannot write $PART"; fi
}
part_off() {
    [ -e "$PART" ] || { rmdir "$D/preload" 2>/dev/null; return 0; }
    rm -f "$PART"
    if [ -e "$PART" ]; then fail "cannot remove $PART"; else say "our part of the shared LD_PRELOAD list removed"; fi
    rmdir "$D/preload" 2>/dev/null
}
one_part() {   # one_part <part file> <library>: our part of one more shared list
    [ -f "$1" ] && [ "$(cat "$1")" = "$2" ] && return 0
    if mkdir -p "$D/preload" && echo "$2" > "$1"; then say "our part of the shared LD_PRELOAD list: $1"
    else fail "cannot write $1"; fi
}
cp_why_not() { # why wireless CarPlay cannot be switched on here (nothing = it can)
    # "status" of a feature that is not installed: no files of its own to miss yet, only whether this NAC would do
    { [ "$1" = status ] && [ ! -d "$D" ]; } || { [ -f "$D/libnacu02cpw.so" ] && [ -f "$D/libnacu02dipo.so" ] && [ -f "$D/wireless-cp-run.sh" ] && [ -f "$D/$CPUNIT" ]; } ||
        { echo "a file of the feature is missing (libnacu02cpw.so, libnacu02dipo.so, wireless-cp-run.sh or $CPUNIT) - run install.sh again"; return; }
    [ -f "$SYSD/mms.service" ] && [ -f "$SYSD/oip-pi-dipo.service" ] && [ -f "$SYSD/mdnsd.service" ] ||
        { echo "this NAC has no media, CarPlay or Bonjour service (mms, oip-pi-dipo, mdnsd)"; return; }
    case " $DIPO_MD5S " in
        *" $(md5sum "$DIPO_EXE" 2>/dev/null | cut -c1-32) "*) ;;
        *) echo "the CarPlay service of this NAC is not a known one (firmware 44.07.33.32, 44.07.05.22, 44.06.44.22 or 44.02.16.52)" ;;
    esac
}
track_here() { # can this NAC give the track of a wireless session? (version 8)
    [ "$CP_TRACK" != 0 ] && [ -f "$D/libnacu02trk.so" ] && [ -f "$D/libnacu02trkp.so" ] && [ -f "$D/track-run.sh" ] && sh "$D/track-run.sh" --known
}
cp_on() {      # the parts, the switch files and the watcher of wireless CarPlay
    one_part "$PART_MMS" "$CPWLIB"
    co_l=$DIPOLIB
    if track_here; then co_l=$(printf '%s\n%s' "$co_l" "$TRKLIB"); fi
    if [ "$CP_STALL_WAIT" != 0 ] && [ -f "$D/libnacu02ka.so" ]; then co_l=$(printf '%s\n%s' "$co_l" "$KALIB"); fi
    one_part "$PART_DIPO" "$co_l"
    [ -f "$CPW_SWITCH" ] || printf '# NAC UNCHAINED 02 - wireless CarPlay: our library in the media service\non=1\n' > "$CPW_SWITCH" 2>/dev/null
    [ -f "$DIPO_SWITCH" ] || printf '# NAC UNCHAINED 02 - wireless CarPlay: our library in the CarPlay service\non=1\ndev=cea_iap_comm\n' > "$DIPO_SWITCH" 2>/dev/null
}
cp_unit_on() {
    put "$D/$CPUNIT" "$CPUNIT_DST" 644
    if [ ! -L "$CPUNIT_WANTS" ] && [ ! -e "$CPUNIT_WANTS" ]; then
        rw
        [ -d "$WANTSDIR" ] || { touch "$MADE_WANTS" && mkdir -p "$WANTSDIR"; } || rm -f "$MADE_WANTS"   # (the mark first: the undo must know it is ours)
        if ln -s "../$CPUNIT" "$CPUNIT_WANTS" 2>/dev/null; then say "enabled $CPUNIT"
        else fail "cannot enable $CPUNIT ($CPUNIT_WANTS)"; fi
    fi
}
cp_off() {     # cp_off <word for the messages>: nothing of ours near the media and CarPlay services
    if [ -e "$CPUNIT_DST" ] || [ -L "$CPUNIT_WANTS" ] || [ -e "$CPUNIT_WANTS" ]; then
        systemctl stop "$CPUNIT" 2>/dev/null
    fi
    [ -f "$D/wireless-cp-run.sh" ] && sh "$D/wireless-cp-run.sh" --clean    # the Wi-Fi file and our firewall rules for the hotspot
    rm -f "$CPW_SWITCH" "$DIPO_SWITCH"
    for f in "$CPUNIT_WANTS" "$CPUNIT_DST"; do
        [ -e "$f" ] || [ -L "$f" ] || continue
        rw; rm -f "$f"
        if [ -e "$f" ] || [ -L "$f" ]; then fail "cannot remove $f"; else say "$1 - removed $f"; fi
    done
    for f in "$PART_MMS" "$PART_DIPO"; do
        [ -e "$f" ] || continue
        rm -f "$f"
        if [ -e "$f" ]; then fail "cannot remove $f"; else say "$1 - our part $f removed"; fi
    done
    rmdir "$D/preload" 2>/dev/null
}
sync_list() {  # the framework writes the shared drop-in from the parts of all features
    if [ -f "$SYNC" ]; then
        sh "$SYNC" || fail "the shared LD_PRELOAD list could not be written (the lines with !! above)"
    elif [ -e "$D/DISABLED" ] && ! grep -qF "$WLLIB" "$SHARED" 2>/dev/null; then
        :   # switching off with no framework there (an uninstall when nothing is installed): no list names our library
    else
        fail "the framework's $SYNC is missing - run install.sh of this feature again"
    fi
}
drop_dir() {   # drop_dir <folder> <marker>: only a folder this feature made, and only when empty
    [ -e "$2" ] || return 0
    if [ ! -d "$1" ]; then
        rm -f "$2"
    elif [ -z "$(ls -A "$1" 2>/dev/null)" ]; then
        rw
        if rmdir "$1"; then rm -f "$2"; say "DISABLED - removed $1 (made by this feature, now empty)"
        else fail "cannot remove $1 (made by this feature, now empty)"; fi
    fi
}

if [ "$1" = "--status" ]; then
    PORT=5277
    [ -r "$D/config" ] && eval "$(tr -d '\r' < "$D/config")"     # it may have been edited on Windows
    say "state: $([ -e "$D/DISABLED" ] && echo "DISABLED (switched off)" || echo "on")"
    say "  config: PORT=$PORT ($D/config)"
    if [ -f "$SHARED" ] && grep -qF "$WLLIB" "$SHARED"; then sh_t="in it"; else sh_t="NOT in it"; fi
    say "  transport: our part $PART: $(present "$PART"); the shared drop-in $SHARED: $(present "$SHARED"), our library $sh_t"
    say "  watcher unit        $UNIT_DST: $(present "$UNIT_DST"), enabled: $(present "$UNIT_WANTS")"
    say "  program files       $(present "$D/libnacu02wl.so") / $(present "$D/wireless-aa-run.sh")"
    cw=$(cp_why_not status)
    say "  wireless CarPlay: CARPLAY=$CARPLAY$([ -z "$cw" ] || echo "; cannot be on here: $cw")"
    say "    parts $(present "$PART_MMS") / $(present "$PART_DIPO"); watcher unit $(present "$CPUNIT_DST"), enabled: $(present "$CPUNIT_WANTS"); switch files $(present "$CPW_SWITCH") / $(present "$DIPO_SWITCH")"
    say "    program files $(present "$D/libnacu02cpw.so") / $(present "$D/libnacu02dipo.so") / $(present "$D/wireless-cp-run.sh")"
    say "    the track over the hotspot: $(if [ "$CP_TRACK" = 0 ]; then echo "switched off (CP_TRACK=0)"; elif track_here; then echo "on"; else echo "not on this NAC (files missing or another firmware)"; fi)"
    say "    the longer wait for a silent iPhone: $(if [ "$CP_STALL_WAIT" = 0 ]; then echo "switched off (CP_STALL_WAIT=0)"; elif [ -f "$D/libnacu02ka.so" ]; then echo "on"; else echo "libnacu02ka.so is missing"; fi)"
    if [ -z "$R" ]; then
        p=""
        for q in /proc/[0-9]*; do [ "$(cat "$q/comm" 2>/dev/null)" = conn_AndroidAut ] && { p=${q##*/}; break; }; done
        if [ -z "$p" ]; then t="the Android Auto service does not run"
        elif grep -q libnacu02wl "/proc/$p/maps" 2>/dev/null; then t="loaded in the Android Auto service"
        else t="NOT loaded in the Android Auto service (it gets it when the service starts - reboot)"; fi
        w=$(systemctl is-active "$UNIT" 2>/dev/null)
        say "  running now: watcher ${w:-?}; transport $t"
        n=0
        for c in OUTPUT INPUT; do
            iptables -w -S "$c" 2>/dev/null | grep -q -e "--dport $PORT" -e "--sport $PORT" && n=$((n + 1))
        done
        say "  firewall: chains with our rule for port $PORT: $n of 2 (the watcher adds them while it runs)"
        # (version 4) the CarPlay watcher and its four rules for the hotspot (iptables -S shows them with "-m tcp" / "-m udp")
        k=0
        for c in INPUT OUTPUT; do
            m=$(iptables -w -S "$c" 2>/dev/null | grep -c -e "-[io] unifi1 .*--sport 1024:65535 --dport 1024:65535 -j ACCEPT")
            k=$((k + ${m:-0}))
        done
        w=$(systemctl is-active "$CPUNIT" 2>/dev/null)
        say "  CarPlay watcher ${w:-?}; firewall: our rules for wireless CarPlay on the hotspot: $k of 4 (it keeps them while the hotspot is up)"
        a=$(dbus-send --system --print-reply --reply-timeout=3000 --dest=com.contiautomotive.WIFI.MgrService /com/contiautomotive/WIFI/WIFIObject \
                com.contiautomotive.WIFIManager.ApListSta 2>/dev/null | grep -c 'string "[0-9]*\.[0-9]*\.[0-9]*\.[0-9]*"')
        say "  the NAC's hotspot: ${a:-0} device(s) in it now (0 also when the hotspot is off)"
        [ -f /tmp/nacu02-wireless-aa.log ] && say "  watcher log (last 5 lines, no addresses in it):" && tail -n 5 /tmp/nacu02-wireless-aa.log | sed 's/^/      /'
    fi
    exit 0
fi

if [ -e "$D/DISABLED" ]; then
    if [ -e "$UNIT_DST" ] || [ -L "$UNIT_WANTS" ] || [ -e "$UNIT_WANTS" ]; then
        systemctl stop "$UNIT" 2>/dev/null          # the watcher takes its firewall rules out when it stops
    fi
    [ -f "$D/wireless-aa-run.sh" ] && sh "$D/wireless-aa-run.sh" --firewall-off   # and once more, should it not have run
    rm -f "$LINK" "$LINK.new"
    for f in "$UNIT_WANTS" "$UNIT_DST"; do
        [ -e "$f" ] || [ -L "$f" ] || continue
        rw; rm -f "$f"
        if [ -e "$f" ] || [ -L "$f" ]; then fail "cannot remove $f"; else say "DISABLED - removed $f"; fi
    done
    cp_off DISABLED
    part_off
    sync_list
    drop_dir "$WANTSDIR" "$MADE_WANTS"
else
    [ -r "$D/config" ] && eval "$(tr -d '\r' < "$D/config")"
    if [ -f "$D/libnacu02wl.so" ]; then part_on; else fail "$D/libnacu02wl.so is missing - run install.sh again"; fi
    cpw=
    if [ "$CARPLAY" = 1 ]; then
        cpw=$(cp_why_not)
        if [ -z "$cpw" ]; then cp_on
        else cp_off "wireless CarPlay not possible"; fail "wireless CarPlay is not switched on: $cpw (CARPLAY=0 in $D/config takes this message away)"; fi
    else
        cp_off "CARPLAY=0"
    fi
    sync_list
    [ "$CARPLAY" = 1 ] && [ -z "$cpw" ] && cp_unit_on
    put "$D/$UNIT" "$UNIT_DST" 644
    if [ ! -L "$UNIT_WANTS" ] && [ ! -e "$UNIT_WANTS" ]; then
        rw
        [ -d "$WANTSDIR" ] || { touch "$MADE_WANTS" && mkdir -p "$WANTSDIR"; } || rm -f "$MADE_WANTS"   # (the mark first: the undo must know it is ours)
        if ln -s "../$UNIT" "$UNIT_WANTS" 2>/dev/null; then say "enabled $UNIT"
        else fail "cannot enable $UNIT ($UNIT_WANTS)"; fi
    fi
fi

if [ "$changed" = 1 ]; then
    sync
    systemctl daemon-reload 2>/dev/null
fi
[ "$FAILS" = 0 ]
