#!/bin/sh
# ============================================================================
# NAC UNCHAINED - 02 Wireless Android Auto / CarPlay - wireless-cp-run.sh
# (version 9, 25.12: no restart while an iPhone or an adapter that was just
# plugged in is still starting CarPlay over the cable - before, a drop on the
# hotspot counted on until the session over the cable ran, and the restart cut
# it off as it started, up to 3 times in a row;
# version 8, 24.12: only a session over the hotspot counts as ours, a restart
# only for the phone that had the session, Bluetooth asked for again when the
# manager refuses, a copy of the log that outlives a restart of the NAC;
# version 7, 14.12: our own firewall rules for wireless CarPlay while the
# hotspot is up - without the root access of the bench the stock firewall
# lets the iPhone's traffic through only on a cable;
# version 6, 11.12: no restart of mdnsd and the CarPlay service while an
# Android Auto phone of ours is in the hotspot - the Android Auto watcher's
# file /tmp/nacu02-aa-phone; bench 11.12: two such restarts while a phone with
# Android was starting Android Auto, and it stayed on a black screen;
# version 5, 10.12 evening: the NAC's Bluetooth is off while a wireless
# CarPlay session runs, as the Android Auto watcher does for its sessions;
# version 4, 09.12: the limit counts restarts in a row with no session after
# them, the drop is timed after the look, no restart while the iPhone is just
# back on Bluetooth; version 3, 07.12 night: Bonjour and the CarPlay service afresh at every
# hotspot start, a session shorter than the looks is seen too; version 2,
# 07.12: brings a dropped wireless CarPlay session back; version 1, 04.12:
# wireless CarPlay made part of the feature - before, the bench try
# cpw-try.sh version 9 did this by hand)
# Started by nacu-wireless-cp.service; runs as long as the NAC is on.
#
# Wireless CarPlay through the NAC's own hotspot needs three things besides
# our two libraries (libnacu02cpw.so in the media service, libnacu02dipo.so
# in the CarPlay service - both loaded through the shared LD_PRELOAD list):
#  1. the hotspot's name, password, channel and security in the file
#     /tmp/nacu02-cpw.wifi (root only): libnacu02cpw.so gives them to the
#     iPhone over Bluetooth, so that it joins the hotspot. They are read here,
#     on the NAC, from the NAC's own Wi-Fi service (if it does not give them:
#     from the settings file of the running hostapd - never one in the EFS),
#     every time the hotspot comes up. Never printed, never logged - the log
#     holds only how many characters they have;
#  2. the NAC's Bonjour service (mdnsd) and the CarPlay service started afresh
#     for the hotspot: mdnsd is restarted once as soon as the hotspot is up
#     with an address (the CarPlay service restarts with it - it requires
#     mdnsd - and so also loads our libraries as they are now), and again
#     while mdnsd is not in the hotspot's mDNS group (it learns network
#     interfaces only at its own start). Before version 3 only the second:
#     on the bench 07.12 mdnsd was still in the group from an earlier
#     hotspot, nothing was restarted, the CarPlay service kept running from
#     long before, and its first session died after 1.6 s (no answer to the
#     time sync of the receiver, -6722);
#  3. nothing else: the receiver of the CarPlay service does the rest
#     (besides, from version 7, our firewall rules - see below).
# When the hotspot goes down, the Wi-Fi file is removed.
#
# Version 2 - when a session does not come back by itself (bench 07.12,
# journal 5.150-5.153). The CarPlay service calls an iPhone only when its
# Bonjour service newly sees it; after a dropped session the iPhone often
# stays in the hotspot without a new session, and nothing calls it again.
# A restart of mdnsd (the CarPlay service restarts with it, starts afresh and
# looks for the iPhone again) does. So:
#  4. a session dropped (the receiver of the CarPlay service, TCP 7000, had a
#     connection and has none now) and no new one within CP_RECONNECT_WAIT
#     seconds, while a device is in the hotspot: mdnsd is restarted - at most
#     CP_RECONNECT_MAX times (version 4: in a row with no session after them;
#     before, for one hotspot);
#  5. no session at all yet in this hotspot, though a device is in it and the
#     iPhone talks to the NAC over Bluetooth (the Bluetooth copy of
#     ipod-player runs) - for CP_FIRST_WAIT seconds: mdnsd is restarted once
#     for this hotspot.
# Every restart (2, 4, 5): never while a CarPlay session runs (the receiver
# has a connection), at least CP_RESTART_GAP seconds after the one before.
# The log also notes when the Bluetooth talk of the iPhone comes and goes.
#
# Version 3 - a session shorter than the time between two looks is seen too
# (bench 07.12: 3 s, and version 2 saw nothing at all). The Bluetooth talk of
# the iPhone ends when a session starts (the CarPlay service turns it off),
# so when it ends and the receiver has no connection at that look, a session
# came and went: that counts as a drop (4). If the iPhone just left, the
# restarts that follow do no harm - no session runs.
#
# Version 4 (bench 09.12, journal 5.177 and 5.180). The drops come from the
# SDIO bus of the Wi-Fi chip standing still for about 10 s; after each one a
# restart of mdnsd brought the session back - until version 3 had used its 3
# restarts for the whole hotspot and said "left alone" 5 s after the last one.
#  - CP_RECONNECT_MAX now counts restarts IN A ROW with no session after them:
#    every time the receiver has a connection again the count starts afresh.
#    "!! ... left alone" is said no earlier than CP_RESTART_GAP after the last
#    restart (on 09.12 a session came back 10 s after that line).
#  - The drop is timed when the look has ended, not when it began: during the
#    bus stall the look itself stands (iwconfig waits for the chip), and on
#    09.12 the drop was timed 11 s too early, so the restart came 5 s after it.
#  - No restart for a drop while the Bluetooth talk of the iPhone has been
#    there less than CP_BT_GRACE seconds: the iPhone is coming back by itself
#    then. On 09.12 the restart fell 2 s after it came back on Bluetooth, the
#    CarPlay service was down just as the iPhone called it, and no session came.
#
# Version 5 - the NAC's Bluetooth off during a wireless CarPlay session
# (the user, 10.12: as for wireless Android Auto - there the bench showed the
# NAC's Bluetooth on as the cause of the late answers: 61-66 % of them late
# with it on, 4.5 % with it off; Wi-Fi and Bluetooth share the one CSR chip).
# The CarPlay service ends the iPhone's own Bluetooth link as a session starts,
# but the NAC's Bluetooth stays on. Now:
#  - a session of ours = a connection to the receiver (TCP 7000) on one of the
#    hotspot's own addresses (unifi1: its IPv4, or an IPv6 address of it in
#    /proc/net/if_inet6), none on any other link (a cable session runs on
#    usb0), and the iPhone's Bluetooth talk with the NAC is over (the CarPlay
#    service ended it - so switching Bluetooth off cuts nothing in use);
#  - such a session has started: if Bluetooth is on (GetBluetoothStatus), it
#    is switched off (Disable), and /tmp/nacu02-cp-bt-off says so. Off already,
#    or no clear answer: left as it is, and not switched on after the session;
#  - the session has ended: Bluetooth on again (Enable) BT_ON_DELAY seconds
#    later (at most a second more) - unless a session of ours is back by then;
#    a connection on another link (an iPhone on a cable): on again at once;
#    the hotspot down, or the watcher stops: on again at once;
#  - while Bluetooth is off for a session of ours (or due on again), the
#    receiver is looked at every second between the looks, so its end is seen
#    within a second; the Enable is tried 3 times, 10 s apart, then left (said
#    so: the NAC's menu, bt-bench.sh --enable or a restart of the NAC);
#  - a watcher that did not stop cleanly (the file is still there at start):
#    Bluetooth on again at once;
#  - a phone on a cable, or Android Auto: nothing here (the Android Auto
#    watcher has its own rule, with its own file /tmp/nacu02-bt-off).
# BT_OFF=0 in ./config: Bluetooth is left alone - by both watchers.
#
# An Android Auto phone in the hotspot (version 6): the Android Auto watcher
# keeps the empty file /tmp/nacu02-aa-phone while a phone that took its
# connection is in the hotspot (it counts here as a device like the iPhone).
# While it is there, none of the restarts above is made - at the hotspot
# start, for the mDNS group, after a drop, for a first session; they wait,
# and are made once it is gone if they are still due. The log says when it
# comes and goes.
#
# Our firewall rules (version 7; journal 5.213-5.214). The stock firewall
# (/var/oip/iptables, loaded at boot: INPUT and OUTPUT drop by default) lets
# CarPlay through only on usb+ - the DynamicFirewall's Dipo.rules for an
# iPhone on a cable: TCP and UDP, ports 1024-65535 both ways. On the hotspot
# (unifi1) all of that is dropped. The bench never showed it: its root access
# opens INPUT and OUTPUT every 10 s. So while the hotspot is up the watcher
# keeps the same four rules for unifi1 (IPv4; appended - after the stock
# rules, which still drop broken packets and SYN floods first):
#     INPUT  -i unifi1 -p tcp|udp --sport 1024:65535 --dport 1024:65535 -j ACCEPT
#     OUTPUT -o unifi1 -p tcp|udp --sport 1024:65535 --dport 1024:65535 -j ACCEPT
# Bonjour (5353), the receiver (7000), the iPhone's control port and the
# session's other ports are all in that range; DHCP (67, 68) and DNS (53)
# are open in the stock rules already. Checked at every look while the hotspot is
# up (iptables -C) and added again whenever they go missing; removed when the
# hotspot goes down, when the watcher stops, by --clean, and at the first
# look if the hotspot is down then (left by a watcher that did not stop
# cleanly). Not removed when the watcher dies: systemd starts it again in 5 s,
# and a session that runs keeps its way. Only unifi1, and only while it is our
# hotspot (connman never takes unifi1: --nodevice; the NAC's Wi-Fi client is
# unifi0). IPv6 stays closed, as on the bench: the sessions run on IPv4. The
# stock firewall files are never touched.
#
# Version 8 (a Peugeot 508, 24.12):
#  - a session over the cable (an iPhone or a wireless adapter in the USB
#    socket) is not ours: its end is no drop and nothing is restarted for it -
#    unless a phone had a wireless session in this hotspot before it and is still
#    in the hotspot: then it is looked for again, as after a drop.
#    While it runs nothing is restarted either, as before;
#  - after a drop mdnsd is restarted only if the phone that had the session is
#    still in the hotspot (its address is kept in memory, never logged) or an
#    iPhone talks to the NAC over Bluetooth. Before, any device counted - a
#    laptop was enough. If the address is not known, any device counts still;
#  - the Bluetooth manager refused to switch Bluetooth off in both sessions
#    recorded there. The log now has its answer (addresses masked), and it is
#    asked again: 3 times in all, a look at least 10 s later each time. An
#    answer that came too late is noticed by asking for the state;
#  - this log and the one of the Android Auto watcher are copied to
#    /var/temp/nacu02-wireless.log: at once after a drop, otherwise at most
#    once a minute and only when there is something new. The copy of the start
#    before is nacu02-wireless.log.1. CP_KEEP_LOG=0: no copy.
#
# Version 10 (a Peugeot 508, 26.12):
#  - several devices in the hotspot. CarPlay belongs to the one that has it: while a session runs
#    over the cable (an iPhone or an adapter), nobody in the hotspot gets to the receiver; while a
#    phone has a session here, only that phone does - also for CP_HOLD seconds after its session
#    dropped, so that it finds its place free. The others keep the Wi-Fi. One rule of ours, the
#    first in INPUT: new connections to TCP 7000 on unifi1 are refused, but for that phone's
#    address (found again by its hardware address when it comes back with another one; both in
#    memory only). $T/nacu02-cp-busy is there meanwhile: the Android Auto watcher then leaves the
#    hotspot alone. CP_OWNER=0: no such rule;
#  - while a session runs here the chip is asked for its mode (iwconfig) once a minute, not at every look;
#  - the copy of the logs was never written on a NAC: it has no cksum. md5sum now;
#  - the log notes, once a minute, when the Wi-Fi chip stood still (the kernel's own lines);
#  - Bluetooth that was on before the session (the iPhone talked over it), was off as the session
#    started and is still off 20 s after its end is switched on again;
#  - after a drop a look every 2 s. In that car the iPhone never came back by itself, but 5-16 s
#    after each restart made while it talked over Bluetooth. From the cable to the hotspot it took
#    62 s: one restart came before it was on Bluetooth, the next waited for CP_RESTART_GAP. So a
#    restart for a drop is allowed again once it is back on Bluetooth (10 s after the one before)
#    or 17 s after one that brought no session while it stayed on Bluetooth. CP_BT_GRACE is 3 s
#    now, not 10 (2 s was too early on 09.12), and once the iPhone is on Bluetooth only that
#    counts, not CP_RECONNECT_WAIT too.
#
# Version 11 (the same car, 26.12): the track of the wireless session for the Music app and the
#    cluster. track-run.sh runs next to this watcher (CP_TRACK=1) and is looked after here; its
#    copy of ipod-player (-u nacu_track) is not taken for a device on the cable.
#
# Version 12 (the same car, 26.12): the way back after a drop.
#  - after CP_RECONNECT_MAX restarts in a row with no session the watcher does not give up: one more
#    every CP_SLOW seconds, at most CP_SLOW_MAX, while the phone of the session is in the hotspot or
#    an iPhone talks over Bluetooth. The iPhone back on Bluetooth: the quick ones afresh (at most once
#    in 120 s). Before, "left alone" was for good, though the iPhone was there. CP_SLOW=0: as before;
#  - Bluetooth is on again at once after a session (BT_ON_DELAY was 3 s here and in effect 4; it still
#    is for Android Auto), the end of a session is acted on in the same second, and the looks after it
#    are 2 s apart also when Bluetooth had been switched off. A manager that refused 3 times is asked
#    once a minute, 10 times, before it is left;
#  - after a drop the chip is asked for its mode (iwconfig) at most every 10 s, not at every look (up to
#    25 times a minute before); whether the hotspot has its address is still looked at every time;
#  - libnacu02ka.so (CP_STALL_WAIT=1) notes in /tmp/nacu02-cplink.log who ended a session; the end of it
#    goes into the kept copy of the logs.
#
# Version 13 (the same car, 27.12): Bluetooth first, at the start of the hotspot.
#  - the NAC's certificate for CarPlay comes from the Bluetooth talk with the iPhone. On two starts of
#    the NAC the iPhone opened CarPlay over the hotspot 5 and 19 s before that talk was there: the NAC
#    gave an empty certificate, the session ended, and the iPhone did not try again until its Bluetooth
#    was switched off and on. So the four firewall rules are added only once the Bluetooth talk is
#    there (before that the iPhone does not see the NAC's CarPlay on the Wi-Fi), at most CP_BT_FIRST
#    seconds after the hotspot came up. A look every second meanwhile. The restart of mdnsd for the
#    start comes before that, as it did: made in the second the rules were added, it hit the iPhone
#    just as it came, and CarPlay stayed away (the car, 27.12). No session 15 s after the rules: one
#    restart then (CP_FIRST_WAIT, 60 s, is for a hotspot that was not held back). Only for the first session of a
#    hotspot, not with a session that runs already.
#    CP_BT_FIRST=0: as before.
#
# Settings (./config, read at start): CP_BT_FIRST=90 (version 13); CP_TRACK=1 (version 11); CP_OWNER=1, CP_HOLD=60 (version 10); CP_KEEP_LOG=1, CP_MDNSD_RESTART=1, CP_RESTART_MAX=2,
# CP_RESTART_GAP=30, CP_STEP=5, CP_RECONNECT=1, CP_RECONNECT_WAIT=10,
# CP_RECONNECT_MAX=3, CP_SLOW=60, CP_SLOW_MAX=10 (version 12), CP_BT_GRACE=3, CP_FIRST_WAIT=60 (0: no restart for a
# first session); BT_OFF=1, BT_ON_DELAY=0 (version 5, 0 from version 12; shared with the Android
# Auto watcher).
# Log: /tmp/nacu02-wireless-cp.log (states and counts only; kept under 64 KB).
#     sh wireless-cp-run.sh           run (the service does this)
#     sh wireless-cp-run.sh --clean   remove the Wi-Fi file and our firewall rules (stop / DISABLED)
# NACU_ROOT / NACU_TMP / NACU_CP_LOOPS / NACU_CP_NOSLEEP / NACU_CP_EACH /
# NACU_CP_EACH_SUB: only for tests on a PC (with NACU_CP_NOSLEEP the time is the
# looks times CP_STEP, plus the second within the pause between two looks, plus
# the seconds in $NACU_TMP/t-clock if there is such a file; NACU_CP_EACH: a
# program run with the number of each look, before it; NACU_CP_EACH_SUB: one
# run with the look's number and the second, before each look of a second).
# ============================================================================
R=${NACU_ROOT:-}
T=${NACU_TMP:-/tmp}
D=$R/opt/nac-unchained/features/02-wireless-aa
WIFI=$T/nacu02-cpw.wifi
LOG=$T/nacu02-wireless-cp.log
LOG_MAX=65536
AALOG=$T/nacu02-wireless-aa.log
LKLOG=$T/nacu02-cplink.log              # who ended the sessions (libnacu02ka.so, version 12)
KEEPDIR=${NACU_KEEP:-$R/var/temp}
KEEP=$KEEPDIR/nacu02-wireless.log       # the copy that outlives a restart of the NAC (version 8)
MDNSD_UNIT=mdnsd.service
BT_DEV=cea_iap_comm         # the device the media service gives the Bluetooth iAP2 talk
TRK_DEV=nacu_track          # our own player for the track of a wireless session (track-run.sh, version 11)
WIFIDBUS="--dest=com.contiautomotive.WIFI.MgrService /com/contiautomotive/WIFI/WIFIObject com.contiautomotive.WIFIManager"
LOOPS=${NACU_CP_LOOPS:-0}

CP_MDNSD_RESTART=1
CP_RESTART_MAX=2
CP_RESTART_GAP=30
CP_STEP=5
CP_RECONNECT=1
CP_RECONNECT_WAIT=10
CP_RECONNECT_MAX=3
CP_SLOW=60
CP_SLOW_MAX=10
CP_BT_GRACE=3
CP_FIRST_WAIT=60
CP_USB_WAIT=45
BT_OFF=1
BT_ON_DELAY=0
CP_KEEP_LOG=1
CP_OWNER=1
CP_HOLD=60
CP_TRACK=1
CP_BT_FIRST=90
[ -r "$D/config" ] && eval "$(tr -d '\r' < "$D/config")"     # it may have been edited on Windows
case "$CP_RESTART_MAX" in ''|*[!0-9]*) CP_RESTART_MAX=2 ;; esac
case "$CP_RESTART_GAP" in ''|*[!0-9]*) CP_RESTART_GAP=30 ;; esac
case "$CP_STEP" in ''|*[!0-9]*|0) CP_STEP=5 ;; esac
case "$CP_RECONNECT_WAIT" in ''|*[!0-9]*) CP_RECONNECT_WAIT=10 ;; esac
case "$CP_RECONNECT_MAX" in ''|*[!0-9]*) CP_RECONNECT_MAX=3 ;; esac
case "$CP_SLOW" in ''|*[!0-9]*) CP_SLOW=60 ;; esac
case "$CP_SLOW_MAX" in ''|*[!0-9]*) CP_SLOW_MAX=10 ;; esac
case "$CP_BT_GRACE" in ''|*[!0-9]*) CP_BT_GRACE=3 ;; esac
case "$CP_FIRST_WAIT" in ''|*[!0-9]*) CP_FIRST_WAIT=60 ;; esac
case "$CP_USB_WAIT" in ''|*[!0-9]*) CP_USB_WAIT=45 ;; esac
[ "$BT_OFF" = 0 ] || BT_OFF=1
[ "$CP_KEEP_LOG" = 0 ] || CP_KEEP_LOG=1
[ "$CP_OWNER" = 0 ] || CP_OWNER=1
[ "$CP_TRACK" = 0 ] || CP_TRACK=1
case "$CP_HOLD" in ''|*[!0-9]*) CP_HOLD=60 ;; esac
case "$CP_BT_FIRST" in ''|*[!0-9]*) CP_BT_FIRST=90 ;; esac
CPBUSY=$T/nacu02-cp-busy        # CarPlay runs, or its place is kept (version 10; read by the Android Auto watcher)
case "$BT_ON_DELAY" in ''|*[!0-9]*) BT_ON_DELAY=0 ;; esac
BT_WHEN="$BT_ON_DELAY s"; [ "$BT_ON_DELAY" = 0 ] && BT_WHEN="at once"
NBMARK=$T/nacu02-cp-bt-off      # Bluetooth is off because this watcher switched it off (version 5)
AAPHONE=$T/nacu02-aa-phone      # an Android Auto phone of ours is in the hotspot (the Android Auto watcher's, version 6)
NB_DEST=com.contiautomotive.Bluetooth.MgrService
NB_OBJ=/com/contiautomotive/Bluetooth/BtObject
NB_IF=com.contiautomotive.Bluetooth.Manager

# ---- our firewall rules for wireless CarPlay on the hotspot (version 7) ----
CFW_SAID=""; CFW_RE=0; CX_GONE=0; CR=""
cfw_rule() {    # 1-4 -> CR: that rule, as the words for iptables after -C / -A / -D
    case "$1" in
    1) CR="INPUT -i unifi1 -p tcp --sport 1024:65535 --dport 1024:65535 -j ACCEPT" ;;
    2) CR="INPUT -i unifi1 -p udp --sport 1024:65535 --dport 1024:65535 -j ACCEPT" ;;
    3) CR="OUTPUT -o unifi1 -p tcp --sport 1024:65535 --dport 1024:65535 -j ACCEPT" ;;
    4) CR="OUTPUT -o unifi1 -p udp --sport 1024:65535 --dport 1024:65535 -j ACCEPT" ;;
    esac
}
cfw_on() {      # add whichever of the four is missing (appended: after the stock rules)
    co_new=0; co_bad=0
    for co_c in 1 2 3 4; do
        cfw_rule $co_c
        # shellcheck disable=SC2086
        iptables -w -C $CR 2>/dev/null && continue
        # shellcheck disable=SC2086
        if iptables -w -A $CR 2>/dev/null; then co_new=$((co_new + 1)); else co_bad=1; fi
    done
    if [ "$co_bad" = 1 ]; then
        [ "$CFW_SAID" = bad ] || log "!! firewall: a rule of ours for wireless CarPlay on the hotspot could not be added (iptables) - without root access the iPhone may not reach the NAC"
        CFW_SAID=bad
    elif [ "$CFW_SAID" != ok ]; then
        CFW_SAID=ok
        log "firewall: our four rules for wireless CarPlay on the hotspot are in place (unifi1, TCP and UDP, ports 1024-65535 both ways; kept as long as the hotspot runs, added again whenever they go missing)"
    elif [ "$co_new" != 0 ]; then
        CFW_RE=$((CFW_RE + 1))
    fi
}
cfw_off() {     # remove ours, every copy (at most 5 of each); CX_GONE: how many went
    CX_GONE=0
    for cx_c in 1 2 3 4; do
        cfw_rule $cx_c; cx_n=0
        # shellcheck disable=SC2086
        while [ "$cx_n" -lt 5 ] && iptables -w -C $CR 2>/dev/null; do
            # shellcheck disable=SC2086
            iptables -w -D $CR 2>/dev/null && CX_GONE=$((CX_GONE + 1))
            cx_n=$((cx_n + 1))
        done
    done
}

# ---- whose CarPlay it is (version 10) ----
OW_IS=""; OW_IP=""; OW_MAC=""; OW_AT=0; OW_SAID=""
ow_line() {     # our rule as iptables shows it ("-A INPUT ..."), nothing without one
    iptables -w -S INPUT 2>/dev/null | awk '/^-A INPUT / && / -i unifi1 / && / --dport 7000 / && / -j (REJECT|DROP)/ { print; exit }'
}
ow_clear() {    # our rule away, whatever address is in it (at most 5)
    oc_n=0
    while [ "$oc_n" -lt 5 ]; do
        oc_l=$(ow_line); [ -n "$oc_l" ] || return 0
        # shellcheck disable=SC2086
        iptables -w -D ${oc_l#-A } 2>/dev/null || return 1
        oc_n=$((oc_n + 1))
    done
}
ow_set() {      # cable | ADDRESS: everybody in the hotspot refused | everybody but that phone. Missing: put in again
    if [ "$1" = cable ]; then os_s=; else os_s="! -s $1"; fi
    os_c="-i unifi1 -p tcp --dport 7000 --syn"
    # shellcheck disable=SC2086
    if [ "$OW_IS" = "$1" ] && { iptables -w -C INPUT $os_s $os_c -j REJECT --reject-with tcp-reset 2>/dev/null || iptables -w -C INPUT $os_s $os_c -j DROP 2>/dev/null; }; then return 0; fi
    ow_clear
    # shellcheck disable=SC2086
    if iptables -w -I INPUT 1 $os_s $os_c -j REJECT --reject-with tcp-reset 2>/dev/null || iptables -w -I INPUT 1 $os_s $os_c -j DROP 2>/dev/null; then OW_IS=$1; return 0; fi
    [ "$OW_SAID" = bad ] || log "!! firewall: the rule that keeps CarPlay for the device that has it could not be added - any phone in the hotspot may take it"
    OW_SAID=bad; OW_IS=""
}
ow_mac() {      # ADDRESS -> its hardware address
    awk -v p="$1" '$1 == p && $3 == "0x2" && $6 == "unifi1" { print $4; exit }' "$R/proc/net/arp" 2>/dev/null
}
ow_look() {     # H O PEER: sessions on the hotspot, elsewhere, the phone of the one here
    if [ "$2" != 0 ]; then
        [ "$OW_SAID" = cable ] || { [ "$CP_OWNER" = 0 ] || log "CarPlay belongs to the device on the cable - those in the hotspot get the Wi-Fi only"; OW_SAID=cable; }
        : > "$CPBUSY"; OW_IP=""; OW_MAC=""
        [ "$CP_OWNER" = 0 ] || ow_set cable
    elif [ "$1" != 0 ]; then
        : > "$CPBUSY"; OW_AT=$now
        [ -n "$3" ] || return 0                 # no IPv4 address known: nobody is kept out
        if [ "$OW_IP" != "$3" ]; then OW_IP=$3; OW_MAC=""; fi
        [ -n "$OW_MAC" ] || OW_MAC=$(ow_mac "$OW_IP")
        [ "$CP_OWNER" = 0 ] && return 0
        [ "$OW_SAID" = phone ] || [ "$OW_SAID" = bad ] || { log "CarPlay belongs to the phone that has the session - other devices get the Wi-Fi only"; OW_SAID=phone; }
        ow_set "$OW_IP"
    elif [ -n "$OW_IP" ] && [ $((now - OW_AT)) -lt "$CP_HOLD" ]; then
        if [ -n "$OW_MAC" ]; then               # back with another address?
            ol_n=$(awk -v m="$OW_MAC" -v p="$OW_IP" '$4 == m && $3 == "0x2" && $6 == "unifi1" { if ($1 == p) f = 1; n = $1 } END { if (!f && n != "") print n }' "$R/proc/net/arp" 2>/dev/null)
            if [ -n "$ol_n" ]; then
                OW_IP=$ol_n; PEER=$OW_IP; log "the phone of the session is back in the hotspot with another address"
            fi
        fi
        [ "$CP_OWNER" = 0 ] || ow_set "$OW_IP"
    else
        ow_free "$([ -z "$OW_IP" ] || echo " ($CP_HOLD s after the session)")"
    fi
}
ow_free() {     # WHY: the place is free
    rm -f "$CPBUSY"
    if [ -n "$OW_IS" ]; then ow_clear; log "CarPlay is free for any phone again$1"; fi
    OW_IS=""; OW_IP=""; OW_MAC=""; OW_SAID=""
}

if [ "$1" = "--clean" ]; then
    rm -f "$WIFI" "$T/nacu02-cpw.ap" "$T/nacu02-cpw.np" "$CPBUSY"
    cfw_off; ow_clear
    exit 0
fi

log() {
    if [ -f "$LOG" ] && [ "$(wc -c < "$LOG")" -gt "$LOG_MAX" ]; then
        tail -n 200 "$LOG" > "$LOG.new" 2>/dev/null && mv -f "$LOG.new" "$LOG"
    fi
    echo "$(date -u '+%H:%M:%S') $*" >> "$LOG"
}
# ---- the copy of the logs (version 8) ----
K_AT=""; K_SIZE=""; K_NOW=0
if command -v md5sum > /dev/null 2>&1; then K_SUM=md5sum; else K_SUM="wc -c"; fi     # (version 10: a NAC has no cksum)
keep_boot() { sed -n 1p "$R/proc/sys/kernel/random/boot_id" 2>/dev/null; }
keep_start() {  # the copy of the start before becomes .1; the same start (the watcher was restarted): it is written over
    [ "$CP_KEEP_LOG" = 1 ] && [ -f "$KEEP" ] || return 0
    [ "$(sed -n '1s/^start of the NAC: //p' "$KEEP" 2>/dev/null)" = "$(keep_boot)" ] || mv -f "$KEEP" "$KEEP.1" 2>/dev/null
}
keep_log() {    # copy both logs if there is something new; K_NOW=1: now, else at most once a minute
    [ "$CP_KEEP_LOG" = 1 ] && [ -d "$KEEPDIR" ] || return 0
    kl_t=$(mono)
    [ "$K_NOW" = 1 ] || [ -z "$K_AT" ] || [ $((kl_t - K_AT)) -ge 60 ] || return 0
    K_NOW=0
    kl_s=$(cat "$LOG" "$AALOG" "$LKLOG" 2>/dev/null | $K_SUM)
    [ "$kl_s" = "$K_SIZE" ] && return 0
    K_AT=$kl_t
    { echo "start of the NAC: $(keep_boot)"; echo "copied $(date -u '+%Y-%m-%d %H:%M:%S'), second $kl_t of this start"
      echo "== wireless CarPlay"; tail -n 300 "$LOG"; echo "== wireless Android Auto and the hotspot"
      [ ! -f "$AALOG" ] || tail -n 200 "$AALOG"
      [ ! -f "$LKLOG" ] || { echo "== who ended the CarPlay sessions"; tail -n 60 "$LKLOG"; }; } 2>/dev/null > "$KEEP.new"
    if [ "$?" = 0 ] && mv -f "$KEEP.new" "$KEEP" 2>/dev/null; then K_SIZE=$kl_s; else rm -f "$KEEP.new" 2>/dev/null; fi      # (no room: the copy before stays)
}
ST_AT=""; ST_LAST=""; ST_ALL=0
stalls() {      # (version 10) once a minute: the kernel's lines about the Wi-Fi chip standing still (10 s each), new ones only
    [ -n "$ST_AT" ] && [ $((now - ST_AT)) -lt 60 ] && return 0
    ST_AT=$now
    st_o=$(dmesg 2>/dev/null | sed -n 's/^\[ *\([0-9]*\)\.[0-9]*\] mmc0: Timeout waiting for hardware interrupt.*/\1/p' |
        awk -v l="${ST_LAST:-0}" '$1 + 0 > l + 0 { n++; s = s " " $1; e = $1 } END { if (n) print n, e, s }')
    [ -n "$st_o" ] || return 0
    set -- $st_o; ST_ALL=$((ST_ALL + $1)); ST_LAST=$2; st_n=$1; shift 2
    log "the Wi-Fi chip stood still $st_n time(s), until second $* of this start ($ST_ALL since the watcher started)"
}
mono() {    # seconds since the NAC started (they never jump as the clock may); a PC test: the looks times CP_STEP
    if [ -n "$NACU_CP_NOSLEEP" ]; then
        mo_o=; { read -r mo_o < "$T/t-clock"; } 2>/dev/null
        case "$mo_o" in ''|*[!0-9]*) mo_o=0 ;; esac
        echo $((n * CP_STEP + NB_SUB + mo_o)); return
    fi
    mo_u=; { read -r mo_u mo_rest < "$R/proc/uptime"; } 2>/dev/null
    mo_u=${mo_u%%.*}
    case "$mo_u" in ''|*[!0-9]*) date +%s ;; *) echo "$mo_u" ;; esac
}
num() {     # METHOD -> the number the Wi-Fi service answers (it gets 2 s)
    dbus-send --system --print-reply --reply-timeout=2000 $WIFIDBUS.$1 2>/dev/null | awk '$1 == "uint32" { print $2; exit }'
}
chan_of() { # FREQUENCY in GHz (2.412) -> channel; nothing if unknown
    awk -v f="$1" 'BEGIN { m = int(f * 1000 + 0.5); if (m == 2484) print 14; else if (m >= 2412 && m <= 2472) print (m - 2407) / 5 }'
}
ap_mode() { # the mode of unifi1 as iwconfig shows it (Master = an access point is up)
    iwconfig unifi1 2>/dev/null | awk '{ s = s " " $0 } END { if (match(s, /Mode[:=][A-Za-z-]+/)) print substr(s, RSTART + 5, RLENGTH - 5) }'
}
ap_chan() { # the channel unifi1 shows now (nothing if unknown)
    ac_f=$(iwconfig unifi1 2>/dev/null | sed -n 's/.*Frequency[:=]\([0-9.]*\) *GHz.*/\1/p' | head -n 1)
    chan_of "${ac_f:-0}"
}
unifi1_ipv4() { ifconfig unifi1 2>/dev/null | grep -q 'inet addr:'; }
mdnsd_on_unifi1() {     # is the Bonjour service in the mDNS group on unifi1? (IPv4 224.0.0.251)
    awk '/^[0-9]/ { dev = $2 } $1 == "FB0000E0" && dev == "unifi1" { f = 1 } END { exit !f }' "$R/proc/net/igmp" 2>/dev/null
}
receiver_conns() {      # connections to the receiver of the CarPlay service (TCP 7000): a session runs
    awk '$1 != "sl" { n = split($2, a, ":"); if (a[n] == "1B58" && $4 == "01") c++ } END { print c + 0 }' "$R/proc/net/tcp" "$R/proc/net/tcp6" 2>/dev/null
}
devices() {             # devices the NAC knows in the hotspot (ARP, complete) - a count only
    awk 'NR > 1 && $3 == "0x2" && $6 == "unifi1" { n++ } END { print n + 0 }' "$R/proc/net/arp" 2>/dev/null || echo 0
}
phone_here() {          # PEER: is the phone that had the last session still in the hotspot? No address known: any device
    [ -n "$PEER" ] || { [ "$(devices)" != 0 ]; return; }
    awk -v p="$PEER" '$1 == p && $3 == "0x2" && $6 == "unifi1" { f = 1 } END { exit !f }' "$R/proc/net/arp" 2>/dev/null
}
bt_player() {           # 1 if the Bluetooth copy of ipod-player runs ("-u cea_iap_comm"), else 0
    for bp_d in "$R"/proc/[0-9]*; do
        bp_c=; { read -r bp_c < "$bp_d/comm"; } 2>/dev/null
        [ "$bp_c" = ipod-player ] || continue
        if tr '\000' '\n' < "$bp_d/cmdline" 2>/dev/null | awk -v d="$BT_DEV" 'p == "-u" && $0 == d { f = 1 } { p = $0 } END { exit !f }'; then
            echo 1; return 0
        fi
    done
    echo 0
}
usb_player() {          # 1 if an ipod-player runs for a device on the cable (its -u is not the Bluetooth one nor our own), else 0
    for up_d in "$R"/proc/[0-9]*; do
        up_c=; { read -r up_c < "$up_d/comm"; } 2>/dev/null
        [ "$up_c" = ipod-player ] || continue
        if tr '\000' '\n' < "$up_d/cmdline" 2>/dev/null | awk -v d="$BT_DEV" -v t="$TRK_DEV" 'p == "-u" && $0 != "" && $0 != d && $0 != t { f = 1 } { p = $0 } END { exit !f }'; then
            echo 1; return 0
        fi
    done
    echo 0
}
hostapd_conf() {        # the settings file the running hostapd was started with
    for hc_d in "$R"/proc/[0-9]*; do
        hc_c=; { read -r hc_c < "$hc_d/comm"; } 2>/dev/null
        [ "$hc_c" = hostapd ] || continue
        tr '\000' '\n' < "$hc_d/cmdline" 2>/dev/null | grep '\.conf$' | tail -n 1
        return 0
    done
}
wifi_read() {   # writes $WIFI: name, password, channel, security. 0 = written
    umask 077
    dbus-send --system --print-reply --reply-timeout=3000 $WIFIDBUS.ApReadConfig 2>/dev/null |
        awk '$1 == "uint32" { print "u " $2 } $1 == "string" { s = $0; sub(/^[^"]*"/, "", s); sub(/"[^"]*$/, "", s); print "s " s }' \
        > "$T/nacu02-cpw.ap" 2>/dev/null
    # ApReadConfig = (channel, security, password, hidden, ?, name)
    if [ "$(sed -n '3s/^\(.\).*/\1/p' "$T/nacu02-cpw.ap" 2>/dev/null)" = s ] && [ "$(sed -n '6s/^\(.\).*/\1/p' "$T/nacu02-cpw.ap")" = s ]; then
        wr_chan=$(sed -n '1s/^u //p' "$T/nacu02-cpw.ap")
        wr_sec=$(sed -n '2s/^u //p' "$T/nacu02-cpw.ap")
        wr_hid=$(sed -n '4s/^u //p' "$T/nacu02-cpw.ap")
        { sed -n '6s/^s //p' "$T/nacu02-cpw.ap"; sed -n '3s/^s //p' "$T/nacu02-cpw.ap"; } > "$T/nacu02-cpw.np"
        wr_from="the Wi-Fi service"
    else
        wr_conf=$(hostapd_conf)
        case "$wr_conf" in */efs*|*efsBkp*|*.efs*) wr_conf= ;; esac
        if [ -n "$wr_conf" ] && [ -r "$R$wr_conf" ] && grep -q '^ssid=.' "$R$wr_conf"; then
            wr_chan=$(sed -n 's/^channel=\([0-9]*\).*/\1/p' "$R$wr_conf" | head -n 1)
            wr_wpa=$(sed -n 's/^wpa=\([0-9]*\).*/\1/p' "$R$wr_conf" | head -n 1)
            if [ "${wr_wpa:-0}" != 0 ]; then wr_sec=2
            elif grep -q '^wep_key' "$R$wr_conf"; then wr_sec=1
            else wr_sec=0; fi
            wr_hid=$(sed -n 's/^ignore_broadcast_ssid=\([0-9]*\).*/\1/p' "$R$wr_conf" | head -n 1)
            { sed -n 's/^ssid=//p' "$R$wr_conf" | head -n 1; sed -n 's/^wpa_passphrase=//p' "$R$wr_conf" | head -n 1; } > "$T/nacu02-cpw.np"
            wr_from="the settings of the running hostapd"
        else
            rm -f "$T/nacu02-cpw.ap" "$T/nacu02-cpw.np"
            umask 022
            return 1
        fi
    fi
    if [ "${wr_chan:-0}" = 0 ]; then wr_chan=$(ap_chan); fi
    { cat "$T/nacu02-cpw.np"; echo "${wr_chan:-0}"; echo "${wr_sec:-2}"; } > "$WIFI.new" && mv -f "$WIFI.new" "$WIFI"
    chmod 600 "$WIFI" 2>/dev/null
    rm -f "$T/nacu02-cpw.ap" "$T/nacu02-cpw.np"
    umask 022
    log "hotspot settings written for the iPhone (from $wr_from): name $(sed -n 1p "$WIFI" | awk '{ print length($0) }') characters, password $(sed -n 2p "$WIFI" | awk '{ print length($0) }') characters, channel ${wr_chan:-0}, security ${wr_sec:-2}$([ "${wr_hid:-0}" = 0 ] || echo '; the hotspot is HIDDEN - an iPhone may not find it')"
    return 0
}
gap_ok() {      # may mdnsd be restarted now (CP_RESTART_GAP since the last restart of any kind)?
    [ "$last" = 0 ] || [ $((now - last)) -ge "$CP_RESTART_GAP" ]
}
gap_bt() {      # (version 10) for a dropped session: also once the iPhone came back on Bluetooth after the last restart, 10 s after that one, or 17 s after one with the iPhone on Bluetooth all the time
    gap_ok || { [ "$bt" = 1 ] && [ "$bt_at" -gt "$last" ] && [ $((now - last)) -ge 10 ]; } || { [ "$bt" = 1 ] && [ $((now - last)) -ge 17 ]; }
}
mdnsd_restart() {       # WHY: restart mdnsd now, log it
    last=$now
    if systemctl restart "$MDNSD_UNIT" > /dev/null 2>&1; then mr_r=done; else mr_r="FAILED (code $?)"; fi
    log "mdnsd restarted $1 (the CarPlay service restarts with it): $mr_r"
}
yesno() { [ "$1" = 1 ] && echo "there" || echo "not there"; }

# ---- the NAC's Bluetooth while a wireless CarPlay session of ours runs (version 5) ----
# ("bt" above is the iPhone's Bluetooth talk with the NAC; "NB" here is the NAC's own Bluetooth)
NB_OURS=0; NB_MINE=0; NB_WAIT=0; NB_ON_AT=""; NB_WHY=""; NB_TRIES=0; NB_SUB=0; NB_ASKED=0; NB_OFF_AT=""; NB_A4=""; NB_A6=""; NB_TALK=""; NB_BACK=0; NB_BACK_AT=""
hotspot_addrs() {       # the hotspot's own addresses, in the order /proc/net/tcp* shows them after turning: NB_A4, NB_A6
    ha_4=$(ifconfig unifi1 2>/dev/null | sed -n 's/.*inet addr:\([0-9.]*\).*/\1/p' | head -n 1)
    NB_A4=$(echo "$ha_4" | awk -F. 'NF == 4 { printf "%02X%02X%02X%02X", $1, $2, $3, $4 }')
    NB_A6=$(awk '$6 == "unifi1" { printf "%s ", toupper($1) }' "$R/proc/net/if_inet6" 2>/dev/null)
}
receiver_links() {      # the receiver's connections (TCP 7000, established): "ON-THE-HOTSPOT ELSEWHERE" (the loopback not counted)
                        # and, if there is one on the hotspot, the IPv4 address at its other end (version 8)
    awk -v a4="$NB_A4" -v a6=" $NB_A6" -v ow="$OW_IP" '
        function dec(x) { return (index("0123456789ABCDEF", substr(x, 1, 1)) - 1) * 16 + index("0123456789ABCDEF", substr(x, 2, 1)) - 1 }
        $1 == "sl" { next }
        { n = split($2, a, ":"); if (a[n] != "1B58" || $4 != "01") next
          l = a[1]; w = ""
          # each 32-bit word is shown in the byte order of the processor: turned into the network order
          for (i = 0; i < length(l); i += 8) { g = substr(l, i + 1, 8); w = w substr(g, 7, 2) substr(g, 5, 2) substr(g, 3, 2) substr(g, 1, 2) }
          if (length(w) == 32 && substr(w, 1, 24) == "00000000000000000000FFFF") w = substr(w, 25)
          if (w == "7F000001" || w == "00000000000000000000000000000001") next
          if ((a4 != "" && w == a4) || (length(w) == 32 && index(a6, " " w " "))) {
              h++; split($3, b, ":"); g = substr(b[1], length(b[1]) - 7)
              if (length(b[1]) == 8 || substr(b[1], 1, 24) == "0000000000000000FFFF0000")
                  { q = dec(substr(g, 7, 2)) "." dec(substr(g, 5, 2)) "." dec(substr(g, 3, 2)) "." dec(substr(g, 1, 2)); if (p == "" || p != ow) p = q }
          } else o++ }
        END { print h + 0, o + 0, p }' "$R/proc/net/tcp" "$R/proc/net/tcp6" 2>/dev/null
}
nb_call() { dbus-send --system --print-reply --reply-timeout=5000 --dest="$NB_DEST" "$NB_OBJ" "$NB_IF.$1" 2>&1; }
nb_said() {     # the manager's answer in one line for the log: no addresses, not longer than 160 characters
    echo "$1" | tr '\n\t' '  ' | sed 's/[0-9A-Fa-f][0-9A-Fa-f]\([:_-][0-9A-Fa-f][0-9A-Fa-f]\)\{5\}/(address)/g; s/   */ /g' | cut -c1-160
}
nb_start() {    # a session of ours has started: the NAC's Bluetooth off, if it is on
    if [ -n "$NB_ON_AT" ]; then NB_ON_AT=""; log "Bluetooth stays off: the wireless CarPlay session is back before it was to be switched on again"; fi
    [ "$BT_OFF" = 1 ] || return 0
    [ "$NB_MINE" = 1 ] && return 0
    NB_OFF_AT=""
    ns_r=$(nb_call GetBluetoothStatus)
    case "$ns_r" in
    *"boolean true"*) ;;
    *"boolean false"*)
        if [ "$NB_ASKED" != 0 ]; then    # (version 8) we asked for it: the manager did it after its answer
            NB_MINE=1; mono > "$NBMARK"; log "Bluetooth is off now, after we had asked for it (on again $BT_WHEN after the session)"; return 0
        fi
        if [ "$NB_TALK" != "" ] && [ $(( $(mono) - NB_TALK )) -le 60 ]; then      # (version 10) it was on just before: not the user's choice
            NB_BACK=1; log "Bluetooth is off already, but the iPhone talked over it just before - switched on after the session if it stays off"; return 0
        fi
        log "Bluetooth is off already - left so, and not switched on after the session"; return 0 ;;
    *)  [ "$NB_ASKED" = 0 ] || NB_OFF_AT=0; [ "$NB_ASKED" -ge 3 ] || NB_OFF_AT=$(( $(mono) + 10 ))      # asked before: asked again, and looked at once more at the end of the session
        log "the Bluetooth manager gave no clear answer - Bluetooth is left as it is during this session; its answer: $(nb_said "$ns_r")"; return 0 ;;
    esac
    NB_ASKED=$((NB_ASKED + 1))
    ns_r=$(nb_call Disable)
    case "$ns_r" in
    *"method return"*) NB_MINE=1; mono > "$NBMARK"; log "Bluetooth switched off for the wireless CarPlay session (on again $BT_WHEN after its end)" ;;
    *)  if [ "$NB_ASKED" -lt 3 ]; then
            NB_OFF_AT=$(( $(mono) + 10 )); log "the Bluetooth manager did not switch Bluetooth off - asked again in 10 s; its answer: $(nb_said "$ns_r")"
        else
            NB_OFF_AT=0; log "!! the Bluetooth manager did not switch Bluetooth off in $NB_ASKED tries - it stays on during this session; its answer: $(nb_said "$ns_r")"
        fi ;;
    esac
}
nb_due() {      # WHY SECONDS: Bluetooth (if we switched it off) is to be switched on again in so many
    [ "$NB_MINE" = 1 ] || return 0
    NB_WHY=$1; NB_TRIES=0; NB_ON_AT=$(( $(mono) + $2 ))
}
nb_on() {       # WHY: Bluetooth on again now, if we switched it off. 1 = the manager did not do it
    [ "$NB_MINE" = 1 ] || return 0
    no_r=$(nb_call Enable)
    case "$no_r" in *"method return"*) ;; *) return 1 ;; esac
    NB_MINE=0; NB_ON_AT=""; rm -f "$NBMARK"
    log "Bluetooth switched on again ($1)"
}
nb_tick() {     # Bluetooth on again once it is due; 3 tries, 10 s apart
    [ -n "$NB_ON_AT" ] || return 0
    [ "$(mono)" -ge "$NB_ON_AT" ] || return 0
    nb_on "$NB_WHY" && return 0
    NB_TRIES=$((NB_TRIES + 1))
    if [ "$NB_TRIES" -eq 3 ]; then
        NB_ON_AT=$(( $(mono) + 60 )); log "!! the Bluetooth manager did not switch Bluetooth on in 3 tries - asked again once a minute, 10 times"
    elif [ "$NB_TRIES" -gt 3 ] && [ "$NB_TRIES" -lt 13 ]; then
        NB_ON_AT=$(( $(mono) + 60 ))
    elif [ "$NB_TRIES" -ge 13 ]; then
        NB_ON_AT=""; NB_MINE=0; rm -f "$NBMARK"
        log "!! the Bluetooth manager did not switch Bluetooth on in $NB_TRIES tries - it stays off: switch it on in the NAC's menu (or with bt-bench.sh --enable; a restart of the NAC does it too)"
    else
        NB_ON_AT=$(( $(mono) + 10 )); log "the Bluetooth manager did not switch Bluetooth on - asked again in 10 s"
    fi
}
nb_back() {     # (version 10) 20 s after a session that began with Bluetooth off, though it had just been on: still off?
    [ -n "$NB_BACK_AT" ] || return 0
    [ "$NB_OURS" = 0 ] || { NB_BACK_AT=""; return 0; }         # a session again: decided afresh after it
    [ "$(mono)" -ge "$NB_BACK_AT" ] || return 0
    NB_BACK_AT=""; NB_BACK=0
    case "$(nb_call GetBluetoothStatus)" in
    *"boolean false"*) NB_MINE=1; nb_due "it was on before the session and stayed off after it" 0; nb_tick ;;
    esac
}
nb_late() {     # (version 8) the session is over while we were still asking: did the manager switch Bluetooth off after all?
    [ -n "$NB_OFF_AT" ] || return 0
    NB_OFF_AT=""
    case "$(nb_call GetBluetoothStatus)" in *"boolean false"*) NB_MINE=1; mono > "$NBMARK" ;; esac
}
nb_look() {     # TALK: is a session of ours running? (TALK 1: the iPhone's Bluetooth talk with the NAC runs)
    [ "$BT_OFF" = 1 ] || [ "$NB_OURS" = 1 ] || return 0
    nl_r=$(receiver_links)
    case "$nl_r" in [0-9]*" "[0-9]*) ;; *) return 0 ;; esac      # no clear answer: nothing changes now
    set -- "$1" $nl_r
    if [ "$2" != 0 ] && [ "$3" = 0 ]; then
        if [ "$NB_OURS" = 1 ]; then     # (version 8) refused before: asked again
            if [ -n "$NB_OFF_AT" ] && [ "$NB_ASKED" -lt 3 ] && [ "$(mono)" -ge "$NB_OFF_AT" ]; then nb_start; fi
            return 0
        fi
        if [ "$1" = 1 ]; then
            [ "$NB_WAIT" = 1 ] || { NB_WAIT=1; log "a CarPlay session on the hotspot, but the iPhone still talks to the NAC over Bluetooth - Bluetooth is switched off once that talk has ended"; }
            return 0
        fi
        NB_OURS=1; NB_WAIT=0; NB_ASKED=0; nb_start
    else
        NB_WAIT=0
        [ "$NB_OURS" = 1 ] || return 0
        NB_OURS=0; nb_late
        [ "$NB_BACK" = 0 ] || NB_BACK_AT=$(( $(mono) + 20 ))
        if [ "$3" != 0 ]; then nb_due "an iPhone is on a cable" 0
        elif [ "$BT_ON_DELAY" = 0 ]; then nb_due "the wireless CarPlay session has ended" 0      # (version 12)
        else nb_due "$BT_ON_DELAY s after the end of the wireless CarPlay session" $((BT_ON_DELAY + 1)); fi
        nb_tick
    fi
}
pause() {       # to the next look: CP_STEP seconds; while Bluetooth is off for a session of ours (or due on), the receiver every second
    # (version 10) after a drop every 2 s; (version 12) not any more once only the slow restarts are left
    pa_s=$CP_STEP; [ "$up" = 1 ] && [ "$lost_at" != 0 ] && [ "$rc_n" -lt "$CP_RECONNECT_MAX" ] && [ "$pa_s" -gt 2 ] && pa_s=2
    [ "$up" = 1 ] && [ "$gate" = 1 ] && pa_s=1       # (version 13)
    if [ "$NB_MINE" = 1 ] || [ -n "$NB_ON_AT" ]; then
        pk=1
        while [ "$pk" -lt "$pa_s" ] && [ "$STOP" = 0 ]; do
            [ -n "$NACU_CP_NOSLEEP" ] || sleep 1
            NB_SUB=$pk
            [ -n "$NACU_CP_EACH_SUB" ] && "$NACU_CP_EACH_SUB" "$n" "$pk"
            pa_o=$NB_OURS
            [ "$up" = 1 ] && nb_look "$bt"
            nb_tick
            if [ "$pa_o" = 1 ] && [ "$NB_OURS" = 0 ]; then NB_SUB=0; return 0; fi      # (version 12) the session is over: the whole look at once
            pk=$((pk + 1))
        done
        [ -n "$NACU_CP_NOSLEEP" ] || sleep 1
        NB_SUB=0
    else
        [ -n "$NACU_CP_NOSLEEP" ] || sleep "$pa_s"
    fi
}

TRK_PID=""; TRK_N=0
track_tick() {  # (version 11) the track of a wireless session: track-run.sh next to us; started again when it ended, at most 5 times
    [ "$CP_TRACK" = 1 ] && [ -f "$D/track-run.sh" ] && [ -f "$D/libnacu02trk.so" ] || return 0
    [ -n "$TRK_PID" ] && kill -0 "$TRK_PID" 2>/dev/null && return 0
    [ "$TRK_N" -lt 5 ] || return 0
    TRK_N=$((TRK_N + 1))
    sh "$D/track-run.sh" > /dev/null 2>&1 < /dev/null &
    TRK_PID=$!
}
track_off() { [ -z "$TRK_PID" ] || { kill "$TRK_PID" 2>/dev/null; wait "$TRK_PID" 2>/dev/null; TRK_PID=""; }; }

STOP=0
trap 'STOP=1' TERM INT
trap '' HUP
keep_start
log "started (version 13): mdnsd restart at the hotspot start and for its group $([ "$CP_MDNSD_RESTART" = 1 ] && echo "on, at most $CP_RESTART_MAX" || echo off); after a dropped session $([ "$CP_RECONNECT" = 1 ] && echo "on, after $CP_RECONNECT_WAIT s, at most $CP_RECONNECT_MAX in a row with no session after them$([ "$CP_SLOW" = 0 ] || echo " and then one every $CP_SLOW s, at most $CP_SLOW_MAX"), not within $CP_BT_GRACE s after the iPhone is back on Bluetooth" || echo off); for a first session $([ "$CP_FIRST_WAIT" != 0 ] && echo "after $CP_FIRST_WAIT s, once" || echo off); restarts at least $CP_RESTART_GAP s apart; a look every $CP_STEP s"
log "Bluetooth: $([ "$BT_OFF" = 1 ] && echo "off while a wireless CarPlay session of ours runs, on again $BT_WHEN after its end (an iPhone on a cable changes nothing)" || echo "left alone (BT_OFF=0 in the config)")"
log "several devices: $([ "$CP_OWNER" = 1 ] && echo "CarPlay stays with the one that has it, its place is kept $CP_HOLD s after a drop" || echo "any phone may take CarPlay (CP_OWNER=0 in the config)")"
up=0; n=0; bt=0; lost_at=0; sess=0; ap_t=0; rc_n=0; gate=0
rm -f "$CPBUSY"; ow_clear        # left by a watcher that did not stop cleanly
if [ -e "$NBMARK" ]; then NB_MINE=1; nb_due "a watcher that did not stop cleanly had switched it off" 0; nb_tick; fi
while [ "$STOP" = 0 ]; do
    n=$((n + 1))
    [ -n "$NACU_CP_EACH" ] && "$NACU_CP_EACH" "$n"
    nb_tick
    track_tick
    # (version 10) iwconfig asks the chip itself: once a minute only while a session runs here;
    # (version 12) after a drop at most every 10 s, the first time 10 s after it
    lk_t=$(mono)
    if [ "$up" = 1 ] && { { [ "$sess" = 1 ] && [ $((lk_t - ap_t)) -lt 60 ]; } || { [ "$lost_at" != 0 ] && [ $((lk_t - ap_t)) -lt 10 ]; } || { [ "$gate" = 1 ] && [ $((lk_t - ap_t)) -lt 5 ]; }; }; then ap_m=Master
    else ap_m=$(ap_mode); ap_t=$(mono); fi
    if [ "$ap_m" = Master ] && unifi1_ipv4; then
        if [ "$up" = 0 ]; then
            up=1; have=0; restarts=0; last=0; said_busy=0; said_max=0; said_fail=0; fresh=0
            sess=0; ever=0; drops=0; lost_at=0; rc_n=0; rc_s=0; said_slow=0; gave=0; again_at=0; said_nodev=0; first_at=0; first_done=0; bt=0
            bt_at=0; said_grace=0; aa=0; PEER=""; cable=0; usb=0; usb_at=0; said_usb=0; hold=0
            log "the hotspot is up"
            # (version 13) CarPlay on it only with the Bluetooth talk
            gate=0; first_w=$CP_FIRST_WAIT
            if [ "$CP_BT_FIRST" != 0 ] && [ "$(receiver_conns)" = 0 ]; then
                gate=1; gate_at=$(mono); gate_bt=; cfw_off
                [ "$(bt_player)" = 1 ] || log "the iPhone is not on Bluetooth yet - CarPlay is opened on the hotspot once it is, at most $CP_BT_FIRST s from now (before that the NAC has no certificate for it)"
            fi
        fi
        if [ "$gate" = 1 ]; then
            gt_t=$(mono); gt_s=$((gt_t - gate_at))
            if [ "$(bt_player)" = 1 ]; then [ -n "$gate_bt" ] || gate_bt=$gt_t; else gate_bt=; fi
            # (its player younger than a second gives no certificate yet)
            if [ -n "$gate_bt" ] && [ $((gt_t - gate_bt)) -ge 1 ]; then gate=0; [ "$gt_s" -lt 3 ] || first_w=15; log "the iPhone is on Bluetooth - CarPlay is opened on the hotspot now, $gt_s s after it came up"
            elif [ "$gt_s" -ge "$CP_BT_FIRST" ]; then gate=0; log "no iPhone on Bluetooth in $gt_s s - CarPlay is opened on the hotspot all the same"
            fi
        fi
        # (version 7) our firewall rules for it - before the iPhone gets the hotspot settings and
        # before mdnsd restarts; at every look, added again whenever they go missing
        [ "$gate" = 1 ] || cfw_on
        if [ "$have" = 0 ]; then
            if wifi_read; then have=1
            elif [ "$said_fail" = 0 ]; then said_fail=1; log "!! the hotspot settings could not be read (neither the Wi-Fi service nor the running hostapd gave them) - asked again at every look"; fi
        fi
        c=$(receiver_conns)
        # (version 8) h: on the hotspot - a session of ours; o: on another link (the cable: an iPhone or an adapter)
        hotspot_addrs
        h=$c; o=0; pe=""
        rl=$(receiver_links)
        [ -n "$NB_A4" ] || rl=          # the hotspot's address is not to be had now: not told apart
        case "$rl" in [0-9]*" "[0-9]*) h=${rl%% *}; o=${rl#* }; pe=${o#* }; o=${o%% *} ;; esac
        [ -n "$pe" ] && PEER=$pe
        b=$(bt_player)
        # (version 4) the time once the look has seen everything: while the SDIO bus of the
        # chip stands, iwconfig above waits for it, and a drop seen now happened now
        now=$(mono)
        # (version 10) the drop was seen while the chip still stood: it counts from the chip's return
        [ "$up" = 1 ] && [ "$lost_at" != 0 ] && [ "$h" = 0 ] && [ $((now - lk_t)) -ge 4 ] && lost_at=$now
        ow_look "$h" "$o" "$pe"
        stalls
        # (version 9) a device on the cable: it has CP_USB_WAIT s to start CarPlay by itself, counted from the
        # moment it is plugged in or its session ended - nothing is restarted in that time
        u=$(usb_player)
        if [ "$u" != "$usb" ]; then
            usb=$u; said_usb=0; [ "$usb" = 1 ] && usb_at=$now
            log "an iPhone or an adapter on the cable (its ipod-player) is $(yesno "$usb") now"
        fi
        [ "$usb" = 1 ] && [ "$o" != 0 ] && { usb_at=$now; said_usb=0; }
        hold=0
        if [ "$usb" = 1 ] && [ $((now - usb_at)) -lt "$CP_USB_WAIT" ]; then hold=1; fi
        bt_gone=0
        if [ "$b" != "$bt" ]; then
            if [ "$b" = 0 ]; then bt_gone=1; else bt_at=$now; fi
            bt=$b
            log "the Bluetooth talk of the iPhone (ipod-player of $BT_DEV) is $(yesno "$bt") now"
        fi
        [ "$bt" = 1 ] && NB_TALK=$now
        # the receiver's connection (from the authentication on: a session starts or runs): there, gone, back
        if [ "$o" != 0 ] && [ "$cable" = 0 ]; then
            cable=1; log "a CarPlay session over the cable runs (an iPhone or an adapter) - not ours, its end is no drop"
            if [ "$lost_at" != 0 ]; then lost_at=0; log "nothing is restarted for the drop before it"; fi
        elif [ "$o" = 0 ] && [ "$c" = 0 ] && [ "$cable" = 1 ]; then
            cable=0; log "the CarPlay session over the cable has ended"
            if [ "$sess" = 0 ] && [ -n "$PEER" ]; then
                # a phone went from the hotspot to the cable and the cable is out now: back to the hotspot, as after a drop
                K_NOW=1; lost_at=$now; said_nodev=0; said_grace=0; rc_n=0; rc_s=0; said_slow=0; gave=0
                log "before it a phone had a wireless session in this hotspot - looked for again if it does not come back within $CP_RECONNECT_WAIT s"
            fi
        fi
        if [ "$h" != 0 ]; then
            if [ "$sess" = 0 ]; then
                sess=1; ever=1; said_busy=0
                if [ "$lost_at" != 0 ]; then log "the CarPlay receiver has a connection again, $((now - lost_at)) s after the drop"
                else log "the CarPlay receiver has a connection (a session starts or runs)"; fi
                lost_at=0; said_nodev=0; said_grace=0; rc_n=0; rc_s=0; said_slow=0; gave=0    # (version 4) the restarts in a row start afresh
            fi
        elif [ "$sess" = 1 ] && [ "$o" != 0 ]; then
            sess=0; log "the wireless CarPlay session has ended, one over the cable runs - no drop"
        elif [ "$sess" = 1 ]; then
            K_NOW=1; sess=0; drops=$((drops + 1)); lost_at=$now; ap_t=$now; said_nodev=0; said_grace=0
            log "the CarPlay receiver has lost its connection (drop $drops in this hotspot; devices in the hotspot $(devices), the Bluetooth talk $(yesno "$bt"))$([ "$CP_RECONNECT" = 1 ] && echo " - mdnsd is restarted if no new one comes within $CP_RECONNECT_WAIT s")"
        elif [ "$bt_gone" = 1 ] && [ "$o" = 0 ]; then
            # (version 3) the Bluetooth talk ends when a session starts: with no connection seen, a
            # session came and went between two looks - or the iPhone left
            ever=1; drops=$((drops + 1)); lost_at=$now; said_nodev=0; said_grace=0
            log "the Bluetooth talk of the iPhone ended with no CarPlay session seen: a session shorter than the looks that dropped, or the iPhone left (drop $drops in this hotspot; devices in the hotspot $(devices))$([ "$CP_RECONNECT" = 1 ] && echo " - mdnsd is restarted if no session comes within $CP_RECONNECT_WAIT s")"
        fi
        # (version 12) the quick restarts are used up and an iPhone comes back on Bluetooth: they start afresh
        if [ "$bt" = 1 ] && [ "$bt_at" = "$now" ] && [ "$c" = 0 ] && { [ "$gave" = 1 ] || { [ "$lost_at" != 0 ] && [ "$rc_n" -ge "$CP_RECONNECT_MAX" ]; }; } &&
            [ "$CP_SLOW" != 0 ] && { [ "$again_at" = 0 ] || [ $((now - again_at)) -ge 120 ]; }; then
            again_at=$now; lost_at=$now; rc_n=0; rc_s=0; said_slow=0; gave=0; said_nodev=0; said_grace=0
            log "the iPhone is back on Bluetooth - looked for again as after a drop"
        fi
        # (version 5) the NAC's Bluetooth: off while a session of ours runs
        nb_look "$b"
        nb_back
        # (version 6) an Android Auto phone of ours in the hotspot: no restart while it is there
        a=0; [ -e "$AAPHONE" ] && a=1
        if [ "$a" != "$aa" ]; then
            aa=$a
            if [ "$aa" = 1 ]; then log "an Android Auto phone of ours is in the hotspot (the Android Auto watcher's mark) - mdnsd and the CarPlay service are not restarted while it is there"
            else log "no Android Auto phone of ours in the hotspot now - restarts allowed again"; fi
        fi
        # 2. Bonjour and the CarPlay service afresh for this hotspot: once as it comes up (version 3),
        #    and again while mdnsd is not in its mDNS group
        if [ "$CP_MDNSD_RESTART" = 1 ]; then
            why=
            if [ "$fresh" = 0 ]; then why="at the start of the hotspot, so that Bonjour and the CarPlay service begin afresh"
            elif ! mdnsd_on_unifi1; then why="so that it joins the hotspot"; fi
            if [ -z "$why" ]; then
                :
            elif [ "$c" != 0 ]; then
                if [ "$fresh" = 0 ]; then
                    fresh=1; log "a CarPlay session already runs as the hotspot comes up - mdnsd is not restarted for the start"
                else
                    [ "$said_busy" = 1 ] || { said_busy=1; log "mdnsd is not in the hotspot's mDNS group, but a CarPlay session runs - not restarted now"; }
                fi
            elif [ "$aa" = 1 ]; then :      # (version 6) an Android Auto phone of ours: the restart for the start / the group waits until it is gone
            elif [ "$hold" = 1 ]; then :    # (version 9) a device on the cable starts CarPlay now: the same
            elif [ "$restarts" -ge "$CP_RESTART_MAX" ]; then
                if [ "$fresh" = 0 ]; then fresh=1
                else [ "$said_max" = 1 ] || { said_max=1; log "!! mdnsd is still not in the hotspot's mDNS group after $restarts restart(s) - left alone for this hotspot"; }; fi
            elif gap_ok; then
                restarts=$((restarts + 1)); fresh=1; said_busy=0
                mdnsd_restart "$why (restart $restarts of at most $CP_RESTART_MAX)"
            fi
        fi
        # 4. a dropped session that did not come back
        if [ "$CP_RECONNECT" = 1 ] && [ "$c" = 0 ] && [ "$lost_at" != 0 ] && { [ "$bt" = 1 ] || [ $((now - lost_at)) -ge "$CP_RECONNECT_WAIT" ]; }; then
            if [ "$rc_n" -ge "$CP_RECONNECT_MAX" ] && { [ "$CP_SLOW" = 0 ] || [ "$rc_s" -ge "$CP_SLOW_MAX" ]; }; then
                # (version 4) only once the last restart has had its time
                if gap_ok; then
                    log "!! no CarPlay session again after $((rc_n + rc_s)) restart(s) in a row since the last session - left alone until a session comes back$([ "$CP_SLOW" = 0 ] || echo " or an iPhone comes back on Bluetooth")"
                    lost_at=0; gave=1
                fi
            elif [ "$rc_n" -ge "$CP_RECONNECT_MAX" ] && [ $((now - last)) -lt "$CP_SLOW" ]; then
                # (version 12) not given up: a restart every CP_SLOW seconds from now on
                if [ "$said_slow" = 0 ] && gap_ok; then said_slow=1; log "no CarPlay session again after $rc_n restart(s) in a row - from now on one every $CP_SLOW s, at most $CP_SLOW_MAX, while the phone is there"; fi
            elif [ "$(devices)" = 0 ]; then
                [ "$said_nodev" = 1 ] || { said_nodev=1; log "no device in the hotspot after the drop - nothing restarted while there is none"; }
            elif [ "$bt" = 0 ] && ! phone_here; then
                # (version 8) another device - a laptop, a passenger's phone - is no reason for a restart
                [ "$said_nodev" = 1 ] || { said_nodev=1; log "the phone of the session is not in the hotspot after the drop (other devices: $(devices)) - nothing restarted until it is back"; }
            elif [ "$bt" = 1 ] && [ $((now - bt_at)) -lt "$CP_BT_GRACE" ]; then
                # (version 4) the iPhone is back on Bluetooth: it is coming back by itself now
                [ "$said_grace" = 1 ] || { said_grace=1; log "the iPhone is back on Bluetooth $((now - bt_at)) s ago - no restart within $CP_BT_GRACE s of that, it may be coming back by itself"; }
            elif [ "$aa" = 1 ]; then :      # (version 6) an Android Auto phone of ours: the restart for the drop waits until it is gone
            elif [ "$hold" = 1 ]; then      # (version 9)
                [ "$said_usb" = 1 ] || { said_usb=1; log "the phone (or an adapter) is on the cable - it has $CP_USB_WAIT s to start CarPlay there, nothing is restarted in that time"; }
            elif gap_bt; then
                if [ "$rc_n" -ge "$CP_RECONNECT_MAX" ]; then rc_s=$((rc_s + 1)); rc_w="slow restart $rc_s of at most $CP_SLOW_MAX"
                else rc_n=$((rc_n + 1)); rc_w="restart $rc_n of at most $CP_RECONNECT_MAX in a row with no session"; fi
                mdnsd_restart "because no CarPlay session came back $((now - lost_at)) s after the drop (devices in the hotspot $(devices), the Bluetooth talk $(yesno "$bt"); $rc_w) - the CarPlay service looks for the iPhone again"
            fi
        fi
        # 5. no first session though the iPhone is there
        if [ "$CP_FIRST_WAIT" != 0 ] && [ "$ever" = 0 ] && [ "$first_done" = 0 ] && [ "$c" = 0 ]; then
            if [ "$bt" = 1 ] && [ "$(devices)" != 0 ]; then
                [ "$first_at" != 0 ] || first_at=$now
                if [ $((now - first_at)) -ge "$first_w" ] && [ "$aa" = 0 ] && [ "$hold" = 0 ] && gap_ok; then
                    first_done=1
                    mdnsd_restart "because no CarPlay session came $((now - first_at)) s after the iPhone was in the hotspot and on Bluetooth (once for this hotspot) - the CarPlay service looks for it again"
                fi
            else
                first_at=0
            fi
        fi
    elif [ "$up" = 1 ]; then
        up=0; have=0; gate=0
        rm -f "$WIFI"; cfw_off; ow_free; sess=0; lost_at=0; NB_BACK=0; NB_BACK_AT=""; K_NOW=1
        log "the hotspot is down - the hotspot settings file removed, our firewall rules for it too$([ "$CFW_RE" = 0 ] || echo " (while it was up they had gone missing and were added again $CFW_RE time(s))")"
        CFW_SAID=""; CFW_RE=0
        if [ "$NB_OURS" = 1 ]; then NB_OURS=0; nb_late; nb_due "the hotspot is down, and with it the wireless CarPlay session" 0; nb_tick; fi
        NB_WAIT=0
    elif [ "$n" = 1 ]; then
        # (version 7) the hotspot is down as the watcher starts: rules of ours left by one that did not stop cleanly go
        cfw_off
        [ "$CX_GONE" = 0 ] || log "firewall: $CX_GONE rule(s) of ours left from before (a watcher that did not stop cleanly) - removed, no hotspot now"
    fi
    keep_log
    [ "$LOOPS" != 0 ] && [ "$n" -ge "$LOOPS" ] && break
    pause
done
track_off
if [ "$STOP" = 1 ]; then
    nb_late
    rm -f "$WIFI"; cfw_off; ow_free; log "stopped - the hotspot settings file removed, our firewall rules too"
    nb_on "the watcher stops" || log "!! the Bluetooth manager did not switch Bluetooth on as the watcher stops - the next start of the watcher tries again"
    K_NOW=1; keep_log
fi
exit 0
