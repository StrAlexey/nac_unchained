#!/bin/sh
# ============================================================================
# NAC UNCHAINED - 02 Wireless Android Auto - wireless-aa-run.sh (version 13,
# 11.12: while a phone that answered our transport is in the NAC's hotspot,
# /tmp/nacu02-aa-phone says so, and the CarPlay watcher restarts nothing then
# (bench 11.12: it took the phone for the iPhone come back and restarted the
# CarPlay service twice while Android Auto was starting - black screen).
# Version 12,
# 10.12 evening: whose session runs is told by the service's list of devices.
# The service answers getConnectionState with the state of whatever session
# runs, whatever device it is asked for (bench 10.12: 2 for our old address,
# for the phone on the cable and for the word "bogus" alike). So version 11
# took a session of a phone on a cable for ours and switched Bluetooth off for
# it (bench 10.12, 15:24). Now Bluetooth is off only while our device is in
# the service's list and no phone on a cable is; a phone on a cable seen during
# a session of ours switches it on again at once. Version 11,
# 10.12: Bluetooth is off while a wireless session of ours runs. With the FMUX
# connected Bluetooth is always on, and the phone keeps its Bluetooth link to
# the NAC through the whole wireless session: on the bench 10.12 61-66 % of the
# answers of the link came more than 1 s late; with Bluetooth switched off
# (bt-bench.sh --disable) 4.5 %, all of them from one hang of the Wi-Fi bus
# (journal 5.186). So when a session of ours starts and Bluetooth is on, the
# watcher switches it off (Bluetooth.Manager.Disable, as bt-bench.sh
# --disable), and BT_ON_DELAY seconds after that session has ended it switches
# it on again (Enable, the call the NAC's own Bluetooth application makes when
# it starts) - unless the session is back by then. Only what the watcher
# switched off is switched on again. A phone on a cable is never a reason for
# anything: its session is not ours. The price: no calls through the car while
# a wireless session runs. Version 10,
# 09.12: the keeper also starts the NAC's connection services again. The NAC's
# own restart of the Wi-Fi chip stops 8 of them (InternetApplication - Wi-Fi
# and its menu -, the phone, messages ...) and nothing of the NAC starts them
# again before a reboot: no Wi-Fi interface at all, and the menu switches
# nothing (journal 5.173). On the bench 09.12 the NAC's own script started
# them in 7 s, and 23 s later the NAC itself brought back the hotspot of its
# menu - on the way it had its client of a home network up for some 13 s
# (journal 5.176). So now, after a new Wi-Fi manager, when not all 8 run, the
# chip's restart is over and the NAC has finished its start-up, the keeper runs
# that script (/usr/bin/stopServicesConn.sh start - it leaves those that run
# alone; six of the 8 also start when something calls them over D-Bus); and
# its own call for the hotspot waits until AP_RETURN_NACWAIT seconds after the
# NAC's client interface is there again - the NAC brings back its own state
# first, and a client up during that wait is no reason to give up. Version 9,
# 08.12: the hotspot keeper, a loop of its own in the background. On the
# bench 08.12 19:49 the Wi-Fi bus hung for good, the Wi-Fi service failed, and
# the NAC's own recovery restarted the Wi-Fi chip and the service in 36 s -
# but the hotspot the user had switched on stayed off, and the phone could not
# come back (journal 5.168). Now, when the Wi-Fi service runs again with a new
# Wi-Fi manager and the hotspot had been on just before, the hotspot is
# switched on again - once, with the call the NAC's menu makes, and only while
# the NAC's client of a home network is off. Version 8,
# 26.11: the end of a session is seen also when the phone was alone in the
# hotspot. The Wi-Fi manager answers ApListSta with an error, not with an
# empty list, as soon as nobody is left in the hotspot (bench 24.11, drop
# probe: 19 such answers in a row while the driver's table was empty), and
# an error never counted: on the bench 26.11 every one of 5 phones that
# switched its Wi-Fi off hung 17-19 s, until the service gave up. Now, when
# the list is an error but the hotspot is on, the driver's own table of
# stations (/proc/driver/unifi0) decides. Version 7,
# 25.11: after a start of the NAC no phone is dialled before the NAC has
# finished its own start-up - the stock mark /run/luc_startup_finished, as
# feature 01 waits for it with a phone on a cable. On the bench the session
# began 45 s after the start, the picture was on the screen at 63-68 s, and
# the NAC's own log ran 20-47 s late until about 107 s: everything that
# listens to that log learned of the picture half a minute late (the side
# panels of feature 03 stayed over it for 30 s). Version 6,
# 24.11: a phone that has taken our connection is not given up after 4 s -
# right after the NAC started, the service did not start it in time, the
# unused connection was closed without a word and the phone's head unit
# server went silent until it was started again on the phone; now the
# service is asked again every 6 s for up to 28 s, and transport prototype 8
# keeps the "phone" while this request is in the link file. Version 5,
# 24.11: during a wireless session the hotspot is looked at every second; when
# the session's phone has left it, or the hotspot is off, the transport
# (prototype 7) is told to let its device go at once, as with a pulled cable -
# on the bench such a session hung 18 s before it ended. Version 4, 24.11:
# with transport prototype 6 the service is asked only after a phone has taken
# the connection - on the bench every CEDevice.connect to a laptop in the
# hotspot made Android Auto try to start and fail on the screen, every 35 s.
# Version 3, 22.11: the pid of the Android Auto service is really
# remembered and /proc is read by the shell itself - version 2 walked all of
# /proc with a "cat" a process every 2 s, about 20 % of one core (found by
# session 07). Version 2, 22.11: right after a session has ended, the device
# of that session is asked again every 2 seconds for 30 seconds - on the bench
# the NAC's Wi-Fi bus hung for 10 s and the phone was there again at once
# after it; version 1, 21.11).
# Started by nacu-wireless-aa.service; runs as long as the NAC is on.
#
# The "auto" mode of wl-try.sh (bench 21.11: it works), made a service:
#  - waits until the Android Auto service runs with our transport
#    (libnacu02wl.so, loaded through the shared LD_PRELOAD list of the
#    framework - it gets there when the service starts, i.e. after a reboot);
#  - right after a start of the NAC it first waits for the end of the NAC's
#    start-up: the stock mark /run/luc_startup_finished (it stays until the
#    NAC is switched off), then STARTUP_SETTLE seconds more. Until then it
#    asks nobody anything. If the mark is still missing STARTUP_MAX seconds
#    after the start of the NAC, it goes on without it. A mark that is there
#    when the watcher first looks (it was restarted on a running NAC) means
#    no waiting at all. STARTUP_WAIT=0 in ./config: as before version 7;
#  - every 2 seconds asks the NAC's Wi-Fi manager which devices are in the
#    NAC's own hotspot (ApListSta; nothing when the hotspot is off). When no
#    Android Auto session runs and no phone is on a cable, it tries them one
#    after the other: the request goes into the link file, the transport's
#    own thread dials the device on PORT and answers "took" or "none" in
#    /tmp/nacu02-link.done, and ONLY after "took" the service is asked
#    (CEDevice.connect of our "phone" on USB bus 9). A device without a head
#    unit server never reaches the service. With an older transport
#    (prototype 5 - installed, not yet rebooted: /tmp/nacu02-wl.ready does not
#    name the service's pid) the service is asked first, as before, and the
#    transport dials during its look;
#  - order (README 02, 8.9 point 13): the device of the last session first,
#    then the devices that have just come into the hotspot, then the others;
#    after a failed try it goes on to the next device at once; a device that
#    did not answer is asked again after 6, 6, 9, 9, 21 and then every 30
#    seconds; everybody is asked afresh when somebody comes or goes;
#  - when a session ends it looks again after 2 seconds, and for the next 30
#    seconds the device of that session is asked again every 2 seconds (not
#    after 6, 6, 9 ...);
#  - it keeps two firewall rules of its own (the stock firewall of the NAC lets
#    nothing through on the hotspot): out to PORT on unifi1, and the answers
#    back on that connection. Added with "iptables -A" when missing (checked
#    every round - the stock firewall may load again), removed when it stops.
#    Nothing is written into the stock firewall files.
#  - during a session of ours it looks every second whether the session's
#    phone is still in the hotspot. It counts only clear answers: the
#    hotspot's list without the phone (twice, half a second apart), or the
#    hotspot off (GetApStatus says so), or - when the manager answers the list
#    with an error while the hotspot is on (that is how it answers an empty
#    hotspot) - the driver's own table holding no station of the hotspot at
#    all (twice, half a second apart). A station in that table, or no table,
#    is no clear answer: while the Wi-Fi bus hangs the table keeps the phone. Then it writes the number of the
#    session's request into /tmp/nacu02-drop, and the transport's thread lets
#    our device go at once. No answer, an error or a late one (the Wi-Fi bus
#    may hang for 10 s) changes nothing: then the phone may well come back.
#    The word is taken away at the end of the session, when the watcher stops
#    and when it starts (one that did not stop cleanly may have left it): a
#    restarted watcher numbers its requests from 1 again, and an old word must
#    never meet a new link.
#  - the hotspot keeper (versions 9 and 10; AP_RETURN=0 in ./config: no
#    keeper). A loop of its own, in the background (the main loop may wait
#    half a minute for the Android Auto service or for a phone), every
#    AP_RETURN_STEP seconds: which Wi-Fi manager runs (the pid of wifimgr) and
#    whether its hotspot is on (GetApStatus 30). Another Wi-Fi manager means
#    the Wi-Fi service was restarted - the NAC's own recovery stops it,
#    restarts the Wi-Fi chip and starts it again. Then:
#    1. (version 10; AP_RETURN_SERVICES=0: not done) the NAC's connection
#    services, which that recovery stops and leaves stopped. From 10 s after
#    the new manager appeared on, and only when the NAC has finished its
#    start-up (/run/luc_startup_finished), the chip's restart is over
#    (csr_powerdown not running; csr_powerup, wifi and bluetooth active; none
#    of its files in /tmp) and not all 8 run, the keeper starts them with the
#    NAC's own script (/usr/bin/stopServicesConn.sh start, in the foreground:
#    some 7 s; it leaves those that run alone - six of them also start when
#    something calls them over D-Bus). With all 8 running nothing is done; 130
#    s after the new manager it waits no more. At most AP_RETURN_MAX starts
#    while the watcher runs.
#    The NAC itself then brings back what was chosen in its menu.
#    2. the hotspot: if it was on at most AP_RETURN_WINDOW seconds before the
#    old manager was last seen, it was lost with the restart. The NAC gets the
#    first chance to bring it back: the keeper does nothing before
#    AP_RETURN_SETTLE seconds after the new manager appeared and (version 10)
#    AP_RETURN_NACWAIT seconds after the NAC's client interface (unifi0) is
#    there again - on its way back the NAC has its client up for a while, and
#    that is no reason to give up. If the hotspot is still off then and the
#    NAC's client of a home network is off (unifi0 down, as the menu leaves it
#    when it switches the hotspot on), the keeper asks the Wi-Fi manager to
#    switch its hotspot on: ApEnable, the only call that starts it (the one
#    the menu makes). Once; then it waits up to AP_RETURN_WAIT seconds for the
#    hotspot. With the client on then, nothing is done - never both at once
#    (on the bench that broke the Wi-Fi module within minutes). A hotspot
#    switched off in the menu stays off: the Wi-Fi manager runs on then. At
#    most AP_RETURN_MAX returns while the watcher runs. For AP_RETURN_WAIT
#    seconds after the hotspot is back, a client of the NAC up while it is on
#    is noted ("!!"; nothing is done about it).
#    3. (24.12; AP_AUTOSTART=0: not done) the hotspot after a start of the NAC:
#    as soon as the NAC's Wi-Fi is ready (keeper_ready), when its
#    hotspot has been off for AP_AUTOSTART_SETTLE seconds, the keeper switches it on with the same call.
#    If the NAC's client of a home network is on, it is switched off first, the
#    way the menu does it (AP_AUTOSTART_CLIENT=0: then nothing is done). If the
#    NAC's Wi-Fi is off altogether, it is switched on before that: without it
#    there is no hotspot. Once for a start of
#    the NAC (the empty file /tmp/nacu02-ap-start says it is settled): a hotspot
#    that was on by itself, or that is switched off in the menu later, is left
#    alone. AP_AUTOSTART_MAX seconds after
#    the start-up the keeper stops trying.
#    Nothing is written anywhere, no setting is changed. When the watcher ends,
#    so does the keeper (and the NAC's script, if it runs at that moment: the
#    services it has not started yet stay stopped until a reboot).
#  - Bluetooth (versions 11 and 12; BT_OFF=0 in ./config: left alone). While
#    a session runs, every round the service's list of devices
#    (getCEDeviceList): a session of ours is our device (bus 9 - only our
#    transport is there) in it and no phone on a cable. Such a
#    session has started: if Bluetooth is on (GetBluetoothStatus), it is
#    switched off (Disable), and /tmp/nacu02-bt-off says so. Off already, or no
#    clear answer: left as it is, and not switched on after the session. A
#    phone on a cable comes into the list: Bluetooth on again at once. The
#    session has ended: not before BT_ON_DELAY seconds later (at most a second
#    more, and the moment a dial may take) Bluetooth is switched on again
#    (Enable) - unless a session of ours is back by then: then it stays off.
#    No clear answer about the list: nothing changes that round. The Android
#    Auto service gone (restarted): switched on at once. When the manager does
#    not switch it on, it is asked again 10 s later; after 3 tries the log says
#    so ("!!"). When the watcher stops, Bluetooth it switched off is switched on
#    again; a watcher that finds /tmp/nacu02-bt-off when it starts (the one
#    before did not stop cleanly) switches it on at once. A restart of the NAC
#    switches it on in any case (the NAC's own Bluetooth application does).
#  - The Android Auto phone in the hotspot (version 13, for the CarPlay
#    watcher): a device of the hotspot that took our connection (a session
#    runs, started and ended, or the service did not start it) is an Android
#    Auto phone; while it is in the hotspot, the empty file /tmp/nacu02-aa-phone
#    is there. It goes once a clear list of the hotspot is without that phone,
#    or the hotspot is off, and when the watcher stops (and at its start: a
#    file left by a watcher that did not stop cleanly). Its address stays in
#    memory only. The CarPlay watcher does not restart mdnsd and with it the
#    CarPlay service while the file is there (its restarts broke the start of
#    Android Auto sessions: bench 11.12).
# Log: /tmp/nacu02-wireless-aa.log - numbers only, never an address or a name
# (cut back to its last 500 lines past 256 KB). The transport writes
# /tmp/nacu02-wl.log. With DISABLED next to it, it does nothing (also on the
# boot that switches it off).
#     sh wireless-aa-run.sh                  the watcher (what the unit runs)
#     sh wireless-aa-run.sh --firewall-off   only remove our two firewall rules
#                                            (feature-apply.sh uses it)
#     sh wireless-aa-run.sh --ap-keeper      only the hotspot keeper, in the
#                                            foreground (for the mock test)
# NACU_ROOT / NACU_TMP / NACU_TICK / NACU_STICK / NACU_ROUNDS: only for the mock test.
# NACU_KEEP_ROUNDS: the keeper ends after so many looks; NACU_KEEPER=1: the keeper
# runs next to a watcher with NACU_ROUNDS too (without it, it does not then).
# ============================================================================
D=$(cd "$(dirname "$0")" && pwd)
R=${NACU_ROOT:-}
T=${NACU_TMP:-/tmp}
PORT=5277
STARTUP_WAIT=1                          # 1: after a start of the NAC wait for the end of its start-up before a phone is dialled
STARTUP_SETTLE=3                        # seconds more after the mark has appeared
STARTUP_MAX=180                         # seconds after the start of the NAC: go on without the mark
AP_RETURN=1                             # 1: the hotspot keeper runs (version 9)
AP_RETURN_SERVICES=1                    # 1: it starts the NAC's connection services that its restart of the chip left stopped (version 10)
AP_RETURN_STEP=5                        # seconds between two looks of the keeper
AP_RETURN_WINDOW=90                     # the hotspot on at most so long before the old Wi-Fi manager was last seen
AP_RETURN_SETTLE=20                     # seconds after the new Wi-Fi manager appeared before the keeper asks anything
AP_RETURN_NACWAIT=60                    # ... and after the NAC's client interface is there again (version 10): the NAC's own turn
AP_RETURN_WAIT=60                       # seconds the hotspot gets to come up after the call
AP_RETURN_MAX=3                         # at most so many returns (and starts of the services) while the watcher runs
AP_AUTOSTART=1                          # 1: the keeper switches the hotspot on after a start of the NAC (24.12)
AP_AUTOSTART_SETTLE=10                  # seconds the hotspot and the client must have been off by then: the NAC's own turn
AP_AUTOSTART_CLIENT=1                   # 1: the NAC's client of a home network is switched off for it first; 0: with the client on nothing is done
AP_AUTOSTART_AGAIN=20                   # seconds after the call without a hotspot: the call again, 3 calls at most
AP_AUTOSTART_MAX=180                    # seconds after the end of the NAC's start-up: no more tries
BT_OFF=1                                # 1: Bluetooth off while a wireless session of ours runs (version 11)
BT_ON_DELAY=3                           # seconds after the end of that session before Bluetooth is switched on again
[ -r "$D/config" ] && eval "$(tr -d '\r' < "$D/config")"     # it may have been edited on Windows
case "$PORT" in ''|*[!0-9]*) PORT=5277 ;; esac
{ [ "$PORT" -ge 1 ] && [ "$PORT" -le 65535 ]; } 2>/dev/null || PORT=5277
[ "$STARTUP_WAIT" = 0 ] || STARTUP_WAIT=1
case "$STARTUP_SETTLE" in ''|*[!0-9]*) STARTUP_SETTLE=3 ;; esac
case "$STARTUP_MAX" in ''|*[!0-9]*) STARTUP_MAX=180 ;; esac
[ "$AP_RETURN" = 0 ] || AP_RETURN=1
[ "$AP_RETURN_SERVICES" = 0 ] || AP_RETURN_SERVICES=1
case "$AP_RETURN_STEP" in ''|*[!0-9]*|0) AP_RETURN_STEP=5 ;; esac
case "$AP_RETURN_WINDOW" in ''|*[!0-9]*) AP_RETURN_WINDOW=90 ;; esac
case "$AP_RETURN_SETTLE" in ''|*[!0-9]*) AP_RETURN_SETTLE=20 ;; esac
case "$AP_RETURN_NACWAIT" in ''|*[!0-9]*) AP_RETURN_NACWAIT=60 ;; esac
case "$AP_RETURN_WAIT" in ''|*[!0-9]*|0) AP_RETURN_WAIT=60 ;; esac
case "$AP_RETURN_MAX" in ''|*[!0-9]*) AP_RETURN_MAX=3 ;; esac
[ "$AP_AUTOSTART" = 0 ] || AP_AUTOSTART=1
[ "$AP_AUTOSTART_CLIENT" = 0 ] || AP_AUTOSTART_CLIENT=1
case "$AP_AUTOSTART_AGAIN" in ''|*[!0-9]*|0) AP_AUTOSTART_AGAIN=20 ;; esac
case "$AP_AUTOSTART_SETTLE" in ''|*[!0-9]*) AP_AUTOSTART_SETTLE=10 ;; esac
case "$AP_AUTOSTART_MAX" in ''|*[!0-9]*|0) AP_AUTOSTART_MAX=180 ;; esac
[ "$BT_OFF" = 0 ] || BT_OFF=1
case "$BT_ON_DELAY" in ''|*[!0-9]*) BT_ON_DELAY=3 ;; esac

LOG=$T/nacu02-wireless-aa.log
TLOG=$T/nacu02-wl.log                   # written by the transport in the Android Auto service
LINK=$T/nacu02-link                     # "IP PORT NUMBER" - read by the transport
DONE=$T/nacu02-link.done                # the transport's answer: "NUMBER took|none|busy" (prototype 6)
READY=$T/nacu02-wl.ready                # the pid of the service whose transport dials by itself (prototype 6)
DROP=$T/nacu02-drop                     # "NUMBER": the phone of that request has left the hotspot (read by prototype 7)
BTMARK=$T/nacu02-bt-off                 # there while Bluetooth is off because the watcher switched it off (version 11)
AAPHONE=$T/nacu02-aa-phone              # there while a phone that took our connection is in the hotspot (version 13; read by the CarPlay watcher)
APSTART=$T/nacu02-ap-start              # there once the hotspot of this start of the NAC is settled (AP_AUTOSTART): never twice
DEST=com.contiautomotive.AAPService
BT_DEST=com.contiautomotive.Bluetooth.MgrService
BT_OBJ=/com/contiautomotive/Bluetooth/BtObject
BT_IF=com.contiautomotive.Bluetooth.Manager
WIFI_DEST=com.contiautomotive.WIFI.MgrService
WIFI_OBJ=/com/contiautomotive/WIFI/WIFIObject
IFACE=unifi1                            # the NAC's hotspot
STARTUP_MARK=$R/run/luc_startup_finished   # written by the NAC when its own start-up is over; gone only with a restart
DRV=$R/proc/driver/unifi0               # the Wi-Fi driver's own state, with its table of stations
TICK=${NACU_TICK:-2}                    # seconds between two looks
STICK=${NACU_STICK:-1}                  # ... while a session of ours runs
ROUNDS=${NACU_ROUNDS:-0}                # only for the mock test: end after so many rounds
KEEP_ROUNDS=${NACU_KEEP_ROUNDS:-0}      # only for the mock test: the keeper ends after so many looks
CLIENT_IF=unifi0                        # the NAC's own client of a home network (never on together with the hotspot)
SVC=$R/usr/bin/stopServicesConn.sh      # the NAC's own: "stop" in its restart of the Wi-Fi chip, "start" never (version 10)
# the connection services that script stops and starts (two more names in it have no unit on this NAC)
CONN_UNITS="ovip-core-cea-clients.service ovip-core-cea-service.service ovip-sys-conn-messaging-app.service ovip-sys-conn-phone-app.service ovip-sys-conn-connectionmgr-app.service ovip-sys-conn-counter-agent.service ovip-core-conn-connman-authagent.service ovip-sys-conn-internet-app.service"
CHIP_UNITS="csr_powerdown.service csr_powerup.service wifi.service bluetooth.service"   # the NAC's restart of the Wi-Fi chip
SVC_SETTLE=10                           # seconds after the new Wi-Fi manager appeared before the services are looked at
SVC_GIVEUP=130                          # ... and after which the keeper waits for them no more
MAXLOG=262144

log() { echo "$(date -u +%T) $*" >> "$LOG"; }
now() {         # whole seconds since the NAC started (read by the shell itself: no program is started)
    nw_up=""
    { read -r nw_up nw_rest < "$R/proc/uptime"; } 2>/dev/null
    echo "${nw_up%%.*}"
}

# ---- the Android Auto service and our transport in it ----
# Version 3 (22.11): the pid is remembered for real. Up to version 2 it was looked up
# through $(...) - a subshell, so the memory was lost - and all of /proc was walked with
# one "cat" a process every 2 s: about 20 % of one core (measured by session 07).
AAPID=""
comm_of() {     # PID -> co_c: its command name, read by the shell itself (empty when it is gone)
    co_c=""
    { read -r co_c < "$R/proc/$1/comm"; } 2>/dev/null
}
find_aa() {     # sets AAPID: the Android Auto service, remembered while it lives. Call it
                # directly, never in $(...): a subshell would forget AAPID again.
    if [ -n "$AAPID" ]; then
        comm_of "$AAPID"
        [ "$co_c" = conn_AndroidAut ] && return 0
        AAPID=""
    fi
    for ap_p in "$R"/proc/[0-9]*; do
        comm_of "${ap_p##*/}"
        [ "$co_c" = conn_AndroidAut ] && { AAPID=${ap_p##*/}; return 0; }
    done
    return 1
}
transport_in() {   # is our transport in the Android Auto service? (sets AAPID)
    find_aa && grep -q libnacu02wl "$R/proc/$AAPID/maps" 2>/dev/null
}
call() {        # a D-Bus call to the Android Auto service
    dbus-send --system --print-reply --reply-timeout=8000 --dest="$DEST" /com/contiautomotive/AAPService "$@" 2>&1
}
cstate() {      # URL -> the connection state (1 or 2 = starting / running, 4 = not connected), empty if no reply
    call "$DEST.CEDevice.getConnectionState" string:"AAP_DEVICE_$1" | awk '/int32/ { n++; if (n == 3) print $2 }'
}
busy_other() {  # does the service have a phone that is not ours (one on a cable)?
    call "$DEST.ServiceControl.getCEDeviceList" | grep 'string "AAP_DEVICE_' | grep -q -v "/dev/bus/usb/009/"
}
stations() {    # the addresses of the devices in the NAC's hotspot, one a line (nothing when it is off)
    dbus-send --system --print-reply --reply-timeout=3000 --dest=$WIFI_DEST $WIFI_OBJ \
        com.contiautomotive.WIFIManager.ApListSta 2>/dev/null |
        sed -n 's/.*string "\([0-9]\{1,3\}\.[0-9]\{1,3\}\.[0-9]\{1,3\}\.[0-9]\{1,3\}\)".*/\1/p'
}
ap_state() {    # ADDRESS -> 0 it is in the NAC's hotspot, 1 a clear list without it, 3 the hotspot is off, 2 no clear answer
    as_o=$(dbus-send --system --print-reply --reply-timeout=1500 --dest=$WIFI_DEST $WIFI_OBJ com.contiautomotive.WIFIManager.ApListSta 2>&1)
    case "$as_o" in
    "method return"*)
        printf '%s\n' "$as_o" | grep -qF "string \"$1\"" && return 0
        return 1 ;;
    esac
    # no list: the hotspot off ("WiFi AP manger not ready!"), nobody left in it, or no answer at all
    as_s=$(dbus-send --system --print-reply --reply-timeout=1500 --dest=$WIFI_DEST $WIFI_OBJ com.contiautomotive.WIFIManager.GetApStatus 2>/dev/null |
        awk '/^method return/ { ok = 1 } ok && /int32/ { print $2; exit }')
    case "$as_s" in
    ''|*[!0-9]*) return 2 ;;                    # no clear answer about the hotspot either
    30) ;;                                      # the hotspot is on
    *) return 3 ;;                              # off (31)
    esac
    # On, but no list: the manager answers so when nobody is left in the hotspot (bench 24.11).
    # The driver's own table decides; any station there, or no table, is no clear answer.
    drv_empty && return 1
    return 2
}
drv_empty() {   # 0 = the driver's table could be read and holds no station of the hotspot.
                # A station line is "aid=N state=..." with N 1 or more; aid 0 is the access point
                # the NAC's own client is joined to (the home network), never a device in the hotspot.
    [ -r "$DRV" ] || return 1
    awk '/vif= *[0-9]/ { v = 1 } /aid= *[1-9][0-9]* +state=/ { n++ } END { exit !(v && n == 0) }' "$DRV" 2>/dev/null
}

# ---- the end of the NAC's own start-up (version 7) ----
STARTED=0; ST_ABSENT=0; ST_SEEN=""
nac_started() {  # 0 = a phone may be dialled. Call it directly, never in $(...): it remembers.
    [ "$STARTED" = 1 ] && return 0
    if [ "$STARTUP_WAIT" != 1 ]; then STARTED=1; return 0; fi
    ns_t=$(now); case "$ns_t" in ''|*[!0-9]*) ns_t=0 ;; esac
    if [ -e "$STARTUP_MARK" ]; then
        if [ "$ST_ABSENT" = 0 ]; then STARTED=1; return 0; fi      # it was there before we looked: the NAC is long up
        if [ -z "$ST_SEEN" ]; then
            ST_SEEN=$ns_t
            log "the NAC has finished its start-up ($ns_t s after it started) - $STARTUP_SETTLE s more, then the hotspot is looked at"
        fi
        [ "$ns_t" -ge $((ST_SEEN + STARTUP_SETTLE)) ] || return 1
        STARTED=1; return 0
    fi
    if [ "$ns_t" -ge "$STARTUP_MAX" ]; then
        log "the NAC's mark of a finished start-up is still missing $ns_t s after its start - going on without it"
        STARTED=1; return 0
    fi
    if [ "$ST_ABSENT" = 0 ]; then
        ST_ABSENT=1
        log "the NAC is still starting ($ns_t s after its start) - no phone is dialled until it has finished (at most until $STARTUP_MAX s)"
    fi
    return 1
}

# ---- our two firewall rules ----
FW_SAID=""
fw_rule() {     # OUT|IN -> the rule, as arguments for iptables after -C / -A / -D
    if [ "$1" = OUT ]; then echo "OUTPUT -o $IFACE -p tcp --dport $PORT -m state --state NEW,ESTABLISHED -j ACCEPT"
    else echo "INPUT -i $IFACE -p tcp --sport $PORT -m state --state ESTABLISHED -j ACCEPT"; fi
}
fw_on() {       # add whichever of the two is missing
    fo_new=0; fo_bad=0
    for fo_c in OUT IN; do
        # shellcheck disable=SC2046
        iptables -w -C $(fw_rule $fo_c) 2>/dev/null && continue
        if iptables -w -A $(fw_rule $fo_c) 2>/dev/null; then fo_new=$((fo_new + 1)); else fo_bad=1; fi
    done
    if [ "$fo_bad" = 1 ]; then
        [ "$FW_SAID" = bad ] || log "!! firewall: a rule for port $PORT could not be added (iptables) - the link may be blocked"
        FW_SAID=bad
    elif [ "$fo_new" -gt 0 ] && [ "$FW_SAID" != ok ]; then
        log "firewall: our two rules for port $PORT on $IFACE are in place (added again whenever they go missing)"
        FW_SAID=ok
    fi
}
fw_off() {      # remove ours (every copy)
    for fx_c in OUT IN; do
        fx_n=0
        # shellcheck disable=SC2046
        while [ "$fx_n" -lt 5 ] && iptables -w -C $(fw_rule $fx_c) 2>/dev/null; do
            iptables -w -D $(fw_rule $fx_c) 2>/dev/null; fx_n=$((fx_n + 1))
        done
    done
}

# ---- the hotspot keeper (version 9): the hotspot back after the NAC's own recovery of the Wi-Fi chip ----
# Bench 08.12 19:49 (journal 5.168): the Wi-Fi bus hung for good; the Wi-Fi manager (wifimgr) gave
# up, wifi.service failed, and the NAC's recovery (csr_powerdown) stopped the Wi-Fi and Bluetooth
# services, powered the chip off and on and started the services again in 36 s. The new Wi-Fi
# manager came up with its hotspot off, and nothing switched it on again. Its D-Bus method ApEnable
# is the only thing that starts the hotspot (it posts the event that leads to WIFI_AP_INIT; the
# menu's switch ends there - journal 5.71, 5.170); it does not touch the client of a home network,
# the menu switches that off itself. So the keeper calls it only while the client is off.
# Version 10 (journal 5.173, 5.176): that recovery also stops 8 connection services of the NAC
# ("stopServicesConn.sh stop" in csr_powerdown) and nothing starts them again - among them
# InternetApplication, which brings up the Wi-Fi interfaces and handles the menu's Wi-Fi switch.
# Started with the NAC's own script, they brought back by themselves what was chosen in the menu
# (bench 09.12: the hotspot 23 s later; on the way the client was up from 4 to 17 s).
k_wm=""
keeper_wm() {   # -> k_wm: the pid of the Wi-Fi manager, "" when none runs. Directly, never in $(...)
    if [ -n "$k_wm" ]; then
        comm_of "$k_wm"
        [ "$co_c" = wifimgr ] && return 0
        k_wm=""
    fi
    for kw_p in "$R"/proc/[0-9]*; do
        comm_of "${kw_p##*/}"
        [ "$co_c" = wifimgr ] && { k_wm=${kw_p##*/}; return 0; }
    done
    return 1
}
keeper_ap() {   # -> k_v: the Wi-Fi manager's number for its hotspot (30 on, 31 off), "" without a clear answer
    k_v=$(dbus-send --system --print-reply --reply-timeout=2000 --dest=$WIFI_DEST $WIFI_OBJ com.contiautomotive.WIFIManager.GetApStatus 2>/dev/null |
        awk '/^method return/ { ok = 1 } ok && /int32/ { print $2; exit }')
    case "$k_v" in 30|31) ;; *) k_v="" ;; esac
}
keeper_client() {   # -> 0 the NAC's client interface is up, 1 it is down, 2 not known; k_cf: its flags as read
    k_cf=""
    { read -r k_cf < "$R/sys/class/net/$CLIENT_IF/flags"; } 2>/dev/null
    case "$k_cf" in 0x*) ;; *) k_cf=none; return 2 ;; esac
    case "${k_cf#0x}" in ''|*[!0-9a-fA-F]*) k_cf=none; return 2 ;; esac
    [ $(( $k_cf & 1 )) = 1 ] && return 0       # IFF_UP
    return 1
}
keeper_units() {    # UNITS... -> k_us: their states as systemctl tells them, a word each; k_un: how many words
    k_us=$(systemctl is-active "$@" 2>/dev/null)
    k_un=0; for k_w in $k_us; do k_un=$((k_un + 1)); done
}
keeper_conn() {     # -> k_sn: how many of the NAC's 8 connection services run ("" without a clear answer)
    keeper_units $CONN_UNITS
    k_sn=""
    [ "$k_un" = 8 ] || return
    k_sn=0; for k_w in $k_us; do [ "$k_w" = active ] && k_sn=$((k_sn + 1)); done
}
keeper_chip() {     # 0 = the NAC's restart of the Wi-Fi chip is over; k_cw: what is not over yet
    k_cw=""
    for k_f in DEAD.chip wifi_DEAD.chip bluetooth_DEAD.chip wifi_SERVICE.restart bluetooth_SERVICE.restart; do
        [ -e "$R/tmp/$k_f" ] && k_cw="$k_cw $k_f"
    done
    if [ -n "$k_cw" ]; then k_cw="its files are there:$k_cw"; return 1; fi
    keeper_units $CHIP_UNITS
    if [ "$k_un" != 4 ]; then k_cw="systemctl gave no clear answer about it"; return 1; fi
    set -- $k_us
    case "$1" in inactive|failed|unknown) ;; *) k_cw="csr_powerdown $1"; return 1 ;; esac
    [ "$2" = active ] && [ "$3" = active ] && [ "$4" = active ] && return 0
    k_cw="csr_powerup $2, wifi $3, bluetooth $4"
    return 1
}
keeper_menu() {     # -> k_m: what brings the hotspot back once the keeper leaves it alone
    keeper_conn
    case "$k_sn" in
    8|'') k_m="the NAC's menu can switch it on" ;;
    *) k_m="only $k_sn of the NAC's 8 connection services run - a reboot starts them all" ;;
    esac
}
keeper_swait() {    # WHY: the services are not started now - each reason said once; past SVC_GIVEUP no more waiting
    if [ "$k_ds" -gt "$SVC_GIVEUP" ]; then
        log "!! hotspot keeper: still waiting with the NAC's connection services $k_ds s after the new Wi-Fi manager appeared ($1) - left alone now; if they do not run, a reboot starts them all"
        k_spend=0; return
    fi
    [ "$k_ssaid" = "$1" ] && return
    k_ssaid=$1
    log "hotspot keeper: waiting with the NAC's connection services - $1"
}
keeper_services() {  # (version 10) a new Wi-Fi manager: start the NAC's connection services if its restart of the chip left them stopped
    k_ds=$((k_t - k_new))
    [ "$k_ds" -ge "$SVC_SETTLE" ] || return
    if [ ! -e "$STARTUP_MARK" ]; then keeper_swait "the NAC has not finished its start-up"; return; fi
    if ! keeper_chip; then keeper_swait "its restart of the Wi-Fi chip is not over ($k_cw)"; return; fi
    keeper_conn
    # only some of them may run: six of the 8 also start when something calls them over D-Bus - the
    # others still need the script, and it leaves those that run alone (systemctl start)
    case "$k_sn" in
    '') keeper_swait "systemctl gave no clear answer about them"; return ;;
    8)  log "hotspot keeper: the NAC's 8 connection services all run, $k_ds s after the new Wi-Fi manager appeared - nothing to start"
        k_spend=0; return ;;
    0)  k_sw="none of the NAC's 8 connection services runs" ;;
    *)  k_sw="only $k_sn of the NAC's 8 connection services run" ;;
    esac
    if [ ! -r "$SVC" ]; then
        log "!! hotspot keeper: $k_sw, and its script that starts them ($SVC) is not there - nothing started (a reboot starts them all)"
        k_spend=0; return
    fi
    if [ "$k_sdone" -ge "$AP_RETURN_MAX" ]; then
        log "!! hotspot keeper: $k_sw; they were started $k_sdone times while this watcher runs - left alone now (a reboot starts them all)"
        k_spend=0; return
    fi
    k_sdone=$((k_sdone + 1)); k_sthis=1
    log "hotspot keeper: $k_sw $k_ds s after the new Wi-Fi manager appeared (its restart of the Wi-Fi chip stops them, and nothing of the NAC starts them again) - started now with its own script (stopServicesConn.sh start; start $k_sdone of at most $AP_RETURN_MAX)"
    sh "$SVC" start > /dev/null 2>&1
    k_t2=$(now); case "$k_t2" in ''|*[!0-9]*) k_t2=$k_t ;; esac
    keeper_conn
    if [ "$k_sn" = 8 ]; then
        log "hotspot keeper: all 8 connection services run again ($((k_t2 - k_t)) s) - the NAC itself brings back what was chosen in its menu"
    else
        log "!! hotspot keeper: after the NAC's script ${k_sn:-?} of its 8 connection services run ($((k_t2 - k_t)) s) - a reboot starts them all"
    fi
    k_spend=0; k_t=$k_t2
}
keeper_off() {  # the hotspot is to come back, and it is off (k_v 31) or there is no clear answer (k_v "")
    if [ -n "$k_ask" ]; then                   # asked already: it gets AP_RETURN_WAIT seconds
        if [ $((k_t - k_ask)) -ge "$AP_RETURN_WAIT" ]; then
            keeper_menu
            log "!! hotspot keeper: the hotspot is still not on $((k_t - k_ask)) s after the call - left alone ($k_m)"
            k_pend=0
        fi
        return
    fi
    [ "$k_v" = 31 ] || return                  # no clear answer: look again
    [ $((k_t - k_new)) -ge "$AP_RETURN_SETTLE" ] || return     # the NAC may still bring it back itself
    keeper_client; k_c=$?
    if [ "$k_c" != 0 ] && [ "$k_c" != 1 ]; then
        [ "$k_said" = client ] || { k_said=client; log "hotspot keeper: the state of the NAC's client ($CLIENT_IF) is not known yet - looking again"; }
        return
    fi
    [ -n "$k_ifs" ] || k_ifs=$k_t
    if [ $((k_t - k_ifs)) -lt "$AP_RETURN_NACWAIT" ]; then    # (version 10) the NAC's own turn
        [ "$k_said" = nac ] || { k_said=nac; log "hotspot keeper: the NAC's client interface ($CLIENT_IF) is there - the NAC gets up to $AP_RETURN_NACWAIT s from then to bring the hotspot back itself (its client may be up meanwhile)"; }
        return
    fi
    if [ "$k_done" -ge "$AP_RETURN_MAX" ]; then
        keeper_menu
        log "!! hotspot keeper: the hotspot was switched on again $k_done times while this watcher runs - left alone now ($k_m)"
        k_pend=0; return
    fi
    if [ "$k_c" = 0 ]; then
        log "hotspot keeper: the NAC's client of a home network is on ($CLIENT_IF up, flags $k_cf) - the hotspot is not switched on: never both at once"
        k_pend=0; return
    fi
    k_o=$(dbus-send --system --print-reply --reply-timeout=5000 --dest=$WIFI_DEST $WIFI_OBJ com.contiautomotive.WIFIManager.ApEnable 2>&1)
    case "$k_o" in
    "method return"*)
        k_done=$((k_done + 1)); k_ask=$k_t
        log "hotspot keeper: the hotspot is switched on again (ApEnable, the call the NAC's menu makes; $CLIENT_IF down, flags $k_cf) $((k_t - k_new)) s after the new Wi-Fi manager appeared - return $k_done of at most $AP_RETURN_MAX" ;;
    *"already enabled"*)
        k_ask=$k_t
        log "hotspot keeper: the Wi-Fi manager says its hotspot is already being switched on - waiting for it" ;;
    *"not ready"*)
        [ "$k_said" = ready ] || { k_said=ready; log "hotspot keeper: the Wi-Fi manager is not ready yet - asked again at the next looks"; } ;;
    *)
        k_done=$((k_done + 1)); k_ask=$k_t
        log "!! hotspot keeper: the call to switch the hotspot on got no clear answer (return $k_done of at most $AP_RETURN_MAX) - waiting up to $AP_RETURN_WAIT s for the hotspot" ;;
    esac
}
boot_end() {    # the hotspot of this start of the NAC is settled: never touched again before a restart of the NAC
    k_boot=0; : > "$APSTART"
    [ -z "$1" ] || log "$1"
}
keeper_w() {    # -> k_w: the Wi-Fi manager's number for itself (25 on, 26 off, 38 busy), "" without an answer
    k_w=$(dbus-send --system --print-reply --reply-timeout=2000 --dest=$WIFI_DEST $WIFI_OBJ com.contiautomotive.WIFIManager.GetStatus 2>/dev/null |
        awk '/^method return/ { ok = 1 } ok && /int32/ { print $2; exit }')
}
keeper_ready() { # -> 0 the NAC has made its own choice for its Wi-Fi: from then on the keeper may act (k_bup). By events, not by
                #    the clock: the Wi-Fi manager says it is on; or - with the Wi-Fi off it never does, its service does not even
                #    run - the NAC's Internet application, which makes that choice, has run for SETTLE seconds. Else the end of
                #    the whole start-up, some 30 s later
    [ -z "$k_bup" ] || return 0
    [ -z "$k_wm" ] || keeper_w
    if [ -e "$STARTUP_MARK" ] || [ "$k_t" -ge "$STARTUP_MAX" ]; then :
    elif [ -n "$k_wm" ] && [ "$k_w" = 25 ]; then :
    else
        if [ -z "$k_bia" ]; then
            for kr_p in "$R"/proc/[0-9]*; do
                comm_of "${kr_p##*/}"
                case "$co_c" in InternetApplica*) k_bia=$k_t; break ;; esac
            done
        fi
        [ -n "$k_bia" ] && [ $((k_t - k_bia)) -ge "$AP_AUTOSTART_SETTLE" ] || return 1
    fi
    k_bup=$k_t
}
keeper_boot() { # (24.12) the hotspot after a start of the NAC; k_v as just read
    k_w=""
    if [ "$k_v" = 30 ]; then
        if [ -n "$k_bask" ]; then boot_end "hotspot at the start: on, $((k_t - k_bask)) s after the call"
        else boot_end "hotspot at the start: it is on already - nothing was done"; fi
        return
    fi
    keeper_ready || return
    if [ -n "$k_bask" ]; then                  # asked: it gets AP_RETURN_WAIT seconds
        if [ $((k_t - k_bask)) -ge "$AP_AUTOSTART_AGAIN" ] && [ "$k_v" = 31 ] && [ "$k_ban" -lt 3 ]; then
            keeper_client; if [ $? = 1 ]; then k_bask=""; k_boff=$((k_t - AP_AUTOSTART_SETTLE)); fi     # asked again below
        fi
        [ -z "$k_bask" ] || [ $((k_t - k_bask)) -lt "$AP_RETURN_WAIT" ] ||
            boot_end "!! hotspot at the start: still not on $((k_t - k_bask)) s after the call - left alone"
        [ -z "$k_bask" ] || return
    fi
    if [ $((k_t - k_bup)) -ge "$AP_AUTOSTART_MAX" ]; then
        boot_end "hotspot at the start: not switched on in $AP_AUTOSTART_MAX s ($k_bwhy) - left alone"; return
    fi
    keeper_client; k_c=$?
    # the Wi-Fi service itself first: 25 = on. When it is off (26: Wi-Fi switched off in the menu, or by
    # the step below at the last start - the NAC remembers it), it takes ApEnable but starts no hotspot
    # or says "not ready". When it has been off since the start of the NAC, even the question about the
    # hotspot gets an error, and there may be no client interface yet (in a car, 24.12).
    # Enable brings it to 25 in about 15 s, with the client on
    [ -n "$k_w" ] || keeper_w
    if [ "$k_w" != 25 ]; then
        [ -n "$k_bwo" ] || k_bwo=$k_t
        if [ "$k_c" != 0 ]; then               # the client down or not there: the Wi-Fi is off
            k_boff=""; k_bcl=""; k_bwhy="the Wi-Fi service is not on (state ${k_w:-not known})"
            [ $((k_t - k_bwo)) -ge "$AP_AUTOSTART_SETTLE" ] && [ "$k_ben" -lt 3 ] || return
            [ -z "$k_bea" ] || [ $((k_t - k_bea)) -ge "$AP_AUTOSTART_AGAIN" ] || return
            k_o=$(dbus-send --system --print-reply --reply-timeout=5000 --dest=$WIFI_DEST $WIFI_OBJ com.contiautomotive.WIFIManager.Enable 2>&1)
            k_ben=$((k_ben + 1)); k_bea=$k_t
            # (not taken at the first try: also connman's switch, which the menu has beside it)
            [ "$k_ben" = 1 ] || dbus-send --system --print-reply --reply-timeout=20000 --dest=net.connman /net/connman/technology/wifi net.connman.Technology.SetProperty string:Powered variant:boolean:true >/dev/null 2>&1
            log "hotspot at the start: the NAC's Wi-Fi is off (state ${k_w:-not known}, hotspot ${k_v:-no answer}, client ${k_cf:-?}) - switched on first (time $k_ben of at most 3): $(echo "$k_o" | head -n 1 | cut -c1-90)"
            return
        fi
        [ $((k_t - k_bwo)) -ge 30 ] || return  # the client is up: the service is still busy with it
    else k_bwo=""; fi
    if [ "$k_v" != 31 ]; then k_boff=""; k_bwhy="the Wi-Fi manager gave no clear answer"; return; fi
    # how long a state has to last: with the client up the NAC has made its choice, and after a step of
    # our own nobody else is at it
    k_se=$AP_AUTOSTART_SETTLE
    [ "$k_c" != 0 ] || [ "$k_se" -le 5 ] || k_se=5
    [ "$k_ben$k_bcn" = 00 ] || [ "$k_se" -le 3 ] || k_se=3
    if [ "$k_c" != 1 ]; then                   # up, or not known: never both at once
        k_boff=""
        if [ "$k_c" = 0 ]; then
            k_bwhy="the NAC's client of a home network is on"
            [ "$AP_AUTOSTART_CLIENT" = 1 ] || [ "$k_ben" -gt 0 ] || return    # (switched on by us: off again)
            # the client off first, the way the NAC's menu does it: connman's Wi-Fi switch (Powered). Not
            # the Wi-Fi manager's own Disable: after that it takes ApEnable but starts no hotspot (in a car,
            # 24.12). connman may answer with a timeout although the client goes off: the interface decides.
            # The hotspot follows at a later look, once the client has been down for SETTLE seconds
            [ -n "$k_bcl" ] || k_bcl=$k_t
            [ $((k_t - k_bcl)) -ge "$k_se" ] && [ "$k_bcn" -lt 3 ] || return
            k_bcn=$((k_bcn + 1))
            k_o=$(dbus-send --system --print-reply --reply-timeout=20000 --dest=net.connman /net/connman/technology/wifi net.connman.Technology.SetProperty string:Powered variant:boolean:false 2>&1)
            k_bcl=$(now); case "$k_bcl" in ''|*[!0-9]*) k_bcl=$k_t ;; esac
            if keeper_client; then log "!! hotspot at the start: the NAC's client of a home network is still on after the call to switch it off (time $k_bcn of at most 3): $(echo "$k_o" | head -n 1 | cut -c1-120)"
            else log "hotspot at the start: the NAC's client of a home network was on - switched off, the hotspot follows"; fi
        else k_bwhy="the state of the NAC's client is not known"; fi
        return
    fi
    k_bcl=""
    [ -n "$k_boff" ] || k_boff=$k_t
    [ $((k_t - k_boff)) -ge "$k_se" ] || return
    k_o=$(dbus-send --system --print-reply --reply-timeout=5000 --dest=$WIFI_DEST $WIFI_OBJ com.contiautomotive.WIFIManager.ApEnable 2>&1)
    case "$k_o" in
    "method return"*) log "hotspot at the start: switched on (ApEnable, the call the NAC's menu makes), $k_t s after the start of the NAC" ;;
    *"already enabled"*) log "hotspot at the start: the Wi-Fi manager says it is already being switched on" ;;
    *"not ready"*) k_bwhy="the Wi-Fi manager was not ready"; return ;;      # asked again at the next look
    *) log "!! hotspot at the start: the call got no clear answer - waiting up to $AP_RETURN_WAIT s for the hotspot" ;;
    esac
    k_bask=$k_t; k_ban=$((k_ban + 1))
}
keeper_nowm() { # the same while no Wi-Fi manager has run since the start of the NAC: a call to it starts its service
    k_w=""; keeper_ready || return
    if [ $((k_t - k_bup)) -ge "$AP_AUTOSTART_MAX" ]; then
        boot_end "hotspot at the start: not switched on in $AP_AUTOSTART_MAX s ($k_bwhy) - left alone"; return
    fi
    [ "$k_ben" -lt 3 ] || return
    [ -z "$k_bea" ] || [ $((k_t - k_bea)) -ge "$AP_AUTOSTART_AGAIN" ] || return
    k_o=$(dbus-send --system --print-reply --reply-timeout=10000 --dest=$WIFI_DEST $WIFI_OBJ com.contiautomotive.WIFIManager.Enable 2>&1)
    k_ben=$((k_ben + 1)); k_bea=$k_t
    log "hotspot at the start: the NAC's Wi-Fi manager does not run - started and switched on first (time $k_ben of at most 3): $(echo "$k_o" | head -n 1 | cut -c1-90)"
}
ap_keeper() {   # the keeper's own loop: runs in the background as long as the watcher
    k_parent=$$                                # (in a background subshell $$ is still the watcher's pid)
    k_old=""; k_alive=""; k_on=""; k_pend=0; k_new=0; k_ask=""; k_post=""; k_done=0; k_said=""; k_n=0
    k_ifs=""; k_spend=0; k_sdone=0; k_sthis=0; k_ssaid=""     # (version 10)
    k_boot=$AP_AUTOSTART; k_bup=""; k_boff=""; k_bask=""; k_bcl=""; k_bcn=0; k_ban=0; k_ben=0; k_bea=""; k_bwo=""; k_bia=""; k_bwhy="the Wi-Fi manager did not run"     # (24.12)
    [ -e "$APSTART" ] && k_boot=0              # settled by the watcher before this one
    while :; do
        k_n=$((k_n + 1)); k_v=""
        k_t=$(now); case "$k_t" in ''|*[!0-9]*) k_t=0 ;; esac
        if keeper_wm; then
            if [ -n "$k_old" ] && [ "$k_wm" != "$k_old" ]; then
                # another Wi-Fi manager: the Wi-Fi service was restarted
                k_ask=""; k_post=""; k_said=""; k_ifs=""; k_new=$k_t; k_bask=""; k_boff=""
                if [ "$AP_RETURN" = 0 ]; then :
                elif [ "$AP_RETURN_SERVICES" = 1 ]; then k_spend=1; k_ssaid=""; fi
                if [ "$AP_RETURN" = 0 ]; then :
                elif [ "$k_pend" = 1 ]; then
                    log "hotspot keeper: the Wi-Fi service was restarted once more (another new Wi-Fi manager) - the hotspot is still to come back; the wait starts again"
                elif [ -n "$k_on" ] && [ $((k_alive - k_on)) -le "$AP_RETURN_WINDOW" ]; then
                    k_pend=1; k_sthis=0
                    log "hotspot keeper: the Wi-Fi service was restarted (a new Wi-Fi manager); the hotspot was on $((k_alive - k_on)) s before the old one was last seen - it is to come back: the NAC gets the first chance, then the keeper switches it on (at the earliest in $AP_RETURN_SETTLE s)"
                else
                    log "hotspot keeper: the Wi-Fi service was restarted (a new Wi-Fi manager); the hotspot was not on just before - nothing to bring back"
                fi
                k_on=""
            fi
            k_old=$k_wm; k_alive=$k_t
            [ "$k_spend" = 1 ] && keeper_services        # (it may run the NAC's script: k_t is then the time after it)
            keeper_ap
            if [ "$k_pend" = 1 ] && [ -z "$k_ifs" ]; then  # (version 10) the NAC's client interface there again: the NAC's turn begins
                keeper_client; [ $? -le 1 ] && k_ifs=$k_t
            fi
            if [ "$k_v" = 30 ]; then
                k_on=$k_t
                if [ "$k_pend" = 1 ]; then
                    if [ -n "$k_ask" ]; then log "hotspot keeper: the hotspot is on again, $((k_t - k_ask)) s after the call"
                    elif [ "$k_sthis" = 1 ]; then log "hotspot keeper: the hotspot is on again, $((k_t - k_new)) s after the new Wi-Fi manager appeared - brought back by the NAC itself once its connection services ran again"
                    else log "hotspot keeper: the hotspot is on again by itself, $((k_t - k_new)) s after the new Wi-Fi manager appeared - nothing was done"; fi
                    k_pend=0; k_post=$k_t
                fi
            elif [ "$k_pend" = 1 ]; then
                keeper_off
            fi
            [ "$k_boot" = 1 ] && [ "$k_pend" = 0 ] && keeper_boot
        elif [ "$k_boot" = 1 ] && [ -z "$k_old" ]; then
            keeper_nowm
        fi
        if [ "$k_pend" = 1 ]; then
            # the keeper's own call is due at the earliest SETTLE s after the new manager and NACWAIT s after
            # the client interface is there again; it is given up AP_RETURN_WAIT s twice after that
            k_end=$((k_new + AP_RETURN_SETTLE))
            [ -n "$k_ifs" ] && [ $((k_ifs + AP_RETURN_NACWAIT)) -gt "$k_end" ] && k_end=$((k_ifs + AP_RETURN_NACWAIT))
            if [ "$k_t" -gt $((k_end + 2 * AP_RETURN_WAIT)) ]; then
                keeper_menu
                log "!! hotspot keeper: still no hotspot and no clear answer $((k_t - k_new)) s after the new Wi-Fi manager appeared - left alone ($k_m)"
                k_pend=0
            fi
        fi
        # after a return: the NAC's client must not be up while the hotspot is on (only noted)
        if [ -n "$k_post" ]; then
            if [ $((k_t - k_post)) -gt "$AP_RETURN_WAIT" ]; then k_post=""
            elif [ "$k_v" = 30 ] && keeper_client; then
                log "!! hotspot keeper: the NAC's client of a home network is up while the hotspot that came back is on ($CLIENT_IF up, flags $k_cf) - both at once; only noted"
                k_post=""
            fi
        fi
        [ "$AP_RETURN" = 0 ] && [ "$k_boot" = 0 ] && return 0     # only the hotspot at the start was wanted
        [ "$KEEP_ROUNDS" -gt 0 ] && [ "$k_n" -ge "$KEEP_ROUNDS" ] && return 0
        kill -0 "$k_parent" 2>/dev/null || return 0     # the watcher has gone: so does the keeper
        if [ "$k_boot" = 1 ] && [ -n "$k_bup" ] && [ "$AP_RETURN_STEP" -gt 2 ]; then sleep 2    # the phone is waiting for it
        else sleep "$AP_RETURN_STEP"; fi
    done
}

# ---- one try: ask the service to connect to one device ----
SEQ=-1
LASTURL=""
TLN=0
tlines() {      # the number of lines in the transport's log (0 when it is not there)
    tl_n=$(wc -l < "$TLOG" 2>/dev/null | tr -d ' '); echo "${tl_n:-0}"
}
tlog_new() {    # what the transport wrote since our request (the numbers of requests come round
                # again, so older lines with the same number must not count). Lines, not bytes:
                # "sed -n N,\$p" is in every BusyBox, "tail -c +N" maybe not.
    tn_n=$(tlines)
    if [ "$tn_n" -lt "$TLN" ]; then cat "$TLOG" 2>/dev/null     # the log started again (the service restarted)
    else sed -n "$((TLN + 1)),\$p" "$TLOG" 2>/dev/null; fi
}
own_dial() {    # does the transport in the service dial by itself, before the service is asked (prototype 6)?
    od_p=""
    { read -r od_p < "$READY"; } 2>/dev/null
    [ -n "$AAPID" ] && [ "$od_p" = "$AAPID" ]
}
answer_of() {   # -> an_a: the transport's answer to request SEQ ("took", "none", "busy"); empty while there is none
    an_a=""; an_n=""; an_w=""
    { read -r an_n an_w < "$DONE"; } 2>/dev/null
    [ "$an_n" = "$SEQ" ] && an_a=$an_w
}
MODE_SAID=""
try_one() {     # ADDRESS -> 0 a session runs or starts, 1 nobody answered there, 2 it started and ended, 3 the service did not look,
                #            4 our transport did not answer the request, 5 our transport still shows the device of an earlier request,
                #            6 the phone took our connection, the service did not start it however often asked (version 6)
    if own_dial; then to_own=1; else to_own=0; fi
    if [ "$MODE_SAID" != "$to_own $AAPID" ]; then
        if [ "$to_own" = 1 ]; then log "the transport dials by itself (prototype 6): the service is asked only when a phone has taken the connection"
        else log "the transport is an older one (prototype 5 - until the reboot after an update): the service is asked first, the transport dials during its look"; fi
        MODE_SAID="$to_own $AAPID"
    fi
    SEQ=$((SEQ + 2)); [ "$SEQ" -gt 123 ] && SEQ=1
    to_url=$(printf 'usb:///dev/bus/usb/009/%03d' "$SEQ")
    rm -f "$DONE"
    printf '%s %s %s\n' "$1" "$PORT" "$SEQ" > "$LINK.new" && chmod 644 "$LINK.new" && mv -f "$LINK.new" "$LINK" || return 3
    TLN=$(tlines)
    if [ "$to_own" = 1 ]; then
        # the transport's thread looks every 0.25 s and dials for up to 3 s
        to_t=0
        while [ "$to_t" -lt 30 ]; do                   # fifths of a second: at most 6 s
            usleep 200000; to_t=$((to_t + 1))
            bt_tick                                    # Bluetooth on again in time also while a silent phone is dialled
            answer_of; [ -n "$an_a" ] && break
        done
        case "$an_a" in
        took) ;;                                       # the phone is there: now the service is asked
        none) rm -f "$LINK"; return 1 ;;
        busy) rm -f "$LINK"; return 5 ;;
        *)    rm -f "$LINK"; return 4 ;;
        esac
    fi
    LASTURL=$to_url
    call "$DEST.CEDevice.connect" string:"$to_url" int32:1 > /dev/null
    to_t=0; to_seen=0; to_s=""; to_ask=1
    to_max=24; [ "$to_own" = 1 ] && to_max=68          # half seconds: at most 12 s; 34 s when the phone has taken our connection
    while [ "$to_t" -lt "$to_max" ]; do
        usleep 500000; to_t=$((to_t + 1))
        to_s=$(cstate "$to_url")
        case "$to_s" in 1|2) to_seen=1 ;; esac
        [ "$to_s" = 2 ] && break
        [ "$to_seen" = 1 ] && [ "$to_s" = 4 ] && break
        [ "$to_seen" = 1 ] && continue
        if [ "$to_own" = 0 ]; then
            # the older transport says at once when nobody answered (it dials for up to 3 s)
            tlog_new | grep -q " request $SEQ: nobody answered" && break
            [ "$to_t" -ge 8 ] && break                 # 4 s and the service has not even started
        else
            # The phone has taken our connection: it must not be left unused. An unused
            # connection closed without a word leaves the phone's head unit server silent
            # until it is started again on the phone (bench 20.11, 23.11, and 24.11 18:11,
            # right after the NAC had started: the service did not start the phone in 4 s).
            # Transport prototype 8 keeps the "phone" while this request is in the link
            # file; the service is asked again every 6 s, for up to 28 s.
            tlog_new | grep -q "nobody started the" && break   # the transport let it go (prototypes 6-7: 10 s after the dial)
            [ "$to_t" -ge 56 ] && break
            if [ $((to_t % 12)) = 8 ]; then             # at 4, 10, 16 and 22 s
                fw_on
                call "$DEST.CEDevice.connect" string:"$to_url" int32:1 > /dev/null
                to_ask=$((to_ask + 1))
            fi
        fi
    done
    rm -f "$LINK"                                      # a request nobody took must not fire later
    case "$to_s" in 1|2) SESSION_SEQ=$SEQ; SESSION_OWN=$to_own; return 0 ;; esac
    if [ "$to_own" = 1 ]; then
        [ "$to_seen" = 1 ] && return 2                 # it started and ended again
        return 6                                       # the phone took the link, the service did not start it (asked to_ask times)
    fi
    tlog_new | grep -q " request $SEQ: nobody answered" && return 1
    tlog_new | grep -q " request $SEQ: " && return 2
    return 3
}

# ---- the device lists (kept in memory only; addresses never reach the log) ----
# TRIES: "address:failed_tries:next_try_time" for every device asked without success
tries_get() {   # ADDRESS -> "FAILS NEXT"
    for tg_e in $TRIES; do
        case "$tg_e" in "$1":*) tg_r=${tg_e#*:}; echo "${tg_r%%:*} ${tg_r#*:}"; return ;; esac
    done
    echo "0 0"
}
tries_set() {   # ADDRESS FAILS NEXT
    ts_l=""
    for ts_e in $TRIES; do case "$ts_e" in "$1":*) ;; *) ts_l="$ts_l $ts_e" ;; esac; done
    TRIES="$ts_l $1:$2:$3"
}
in_list() {     # WORD LIST... -> is WORD in the list?
    il_w=$1; shift
    for il_x in "$@"; do [ "$il_x" = "$il_w" ] && return 0; done
    return 1
}

# ---- Bluetooth while a wireless session of ours runs (versions 11 and 12) ----
# Only sessions of ours (the device on bus 9 of our transport, and no phone on a cable):
# the service's state of a session alone does not tell whose it is (version 12).
BT_OURS=0                               # 1: a session of ours is seen (our device in the service's list, no phone on a cable)
BT_MINE=0                               # 1: Bluetooth is off because this watcher switched it off
BT_ON_AT=""; BT_WHY=""; BT_TRIES=0      # when it is to be switched on again and why; failed tries of that
aa_mark_on() {  # ADDRESS: a phone there took our connection - it is an Android Auto phone (version 13)
    AAIP=$1
    [ -e "$AAPHONE" ] && return 0
    : > "$AAPHONE" && log "a phone that answers our transport is in the NAC's hotspot - the CarPlay watcher restarts nothing while it is there"
}
aa_mark_off() { # WHY: that phone is not in the hotspot any more (or the watcher stops)
    AAIP=""
    [ -e "$AAPHONE" ] || return 0
    rm -f "$AAPHONE" && log "the phone that answers our transport is not in the hotspot any more ($1) - the CarPlay watcher may restart again"
}
bt_call() {     # METHOD -> the Bluetooth manager's answer (with its error, if any)
    dbus-send --system --print-reply --reply-timeout=5000 --dest="$BT_DEST" "$BT_OBJ" "$BT_IF.$1" 2>&1
}
bt_session_start() {    # a session of ours has started, or is running again
    if [ -n "$BT_ON_AT" ]; then
        BT_ON_AT=""
        log "Bluetooth stays off: the wireless session is back before it was to be switched on again"
    fi
    [ "$BT_OFF" = 1 ] || return 0
    [ "$BT_MINE" = 1 ] && return 0      # off already, switched off by us
    bs_r=$(bt_call GetBluetoothStatus)
    case "$bs_r" in
    *"boolean true"*) ;;
    *"boolean false"*) log "Bluetooth is off already - left so, and not switched on after the session"; return 0 ;;
    *) log "the Bluetooth manager gave no clear answer - Bluetooth is left as it is during this session"; return 0 ;;
    esac
    bs_r=$(bt_call Disable)
    case "$bs_r" in
    *"method return"*)
        BT_MINE=1; now > "$BTMARK"
        log "Bluetooth switched off for the wireless session (no calls through the car until it ends; on again $BT_ON_DELAY s after its end)" ;;
    *) log "the Bluetooth manager did not switch Bluetooth off - it stays on during this session" ;;
    esac
}
bt_look() {     # a session runs: is it ours? (version 12: one call for the service's list of devices)
    [ "$BT_OFF" = 1 ] || [ "$BT_OURS" = 1 ] || return 0
    bl_l=$(call "$DEST.ServiceControl.getCEDeviceList")
    case "$bl_l" in *"array ["*) ;; *) return 0 ;; esac          # no clear answer: nothing changes this round
    bl_o=0; bl_c=0
    # ours: any device on bus 9 - only our transport is there, and after the switch to an
    # accessory our "phone" has the next number (request 5 -> device 6), as a phone on a cable has
    case "$bl_l" in *'"AAP_DEVICE_usb:///dev/bus/usb/009/'*) bl_o=1 ;; esac
    printf '%s\n' "$bl_l" | grep 'string "AAP_DEVICE_' | grep -q -v "/dev/bus/usb/009/" && bl_c=1
    if [ "$bl_o" = 1 ] && [ "$bl_c" = 0 ]; then
        [ "$BT_OURS" = 1 ] && return 0
        BT_OURS=1; bt_session_start
    elif [ "$BT_OURS" = 1 ]; then
        BT_OURS=0
        if [ "$bl_c" = 1 ]; then bt_due "a phone is on a cable" 0
        else bt_due "$BT_ON_DELAY s after the end of the wireless session" $((BT_ON_DELAY + 1)); fi
        bt_tick
    fi
}
bt_due() {      # WHY SECONDS: Bluetooth (if we switched it off) is to be switched on again in so many
                # seconds - whole seconds of the NAC's clock: SECONDS 4 means more than 3, at most 4
    [ "$BT_MINE" = 1 ] || return 0
    BT_WHY=$1; BT_TRIES=0
    BT_ON_AT=$(( $(now) + $2 ))
}
bt_on() {       # WHY: switch Bluetooth on again - only when we switched it off. 1: the manager did not
    [ "$BT_MINE" = 1 ] || return 0
    bo_r=$(bt_call Enable)
    case "$bo_r" in *"method return"*) ;; *) return 1 ;; esac
    BT_MINE=0; BT_ON_AT=""; rm -f "$BTMARK"
    log "Bluetooth switched on again ($1)"
}
bt_tick() {     # has the time come to switch Bluetooth on again? (nothing is started while nothing is due)
    [ -n "$BT_ON_AT" ] || return 0
    [ "$(now)" -ge "$BT_ON_AT" ] || return 0
    bt_on "$BT_WHY" && return 0
    BT_TRIES=$((BT_TRIES + 1))
    if [ "$BT_TRIES" -ge 3 ]; then
        BT_ON_AT=""; BT_MINE=0; rm -f "$BTMARK"
        log "!! the Bluetooth manager did not switch Bluetooth on in 3 tries - it stays off: switch it on in the NAC's menu (or with bt-bench.sh --enable; a restart of the NAC does it too)"
    else
        BT_ON_AT=$(( $(now) + 10 ))
        log "the Bluetooth manager did not switch Bluetooth on - asked again in 10 s"
    fi
}

KEEPER=""
cleanup() {
    [ -n "$KEEPER" ] && kill "$KEEPER" 2>/dev/null
    rm -f "$LINK" "$LINK.new" "$DONE" "$DROP" "$DROP.new"
    aa_mark_off "the watcher stops"
    fw_off
    bt_on "the watcher stops" || log "!! the Bluetooth manager did not switch Bluetooth on as the watcher stops - the next start of the watcher tries again"
    log "stopped (a running session goes on; our firewall rules are removed)"
    exit 0
}

if [ "$1" = "--firewall-off" ]; then fw_off; exit 0; fi
[ -e "$D/DISABLED" ] && exit 0
if [ "$1" = "--ap-keeper" ]; then ap_keeper; exit 0; fi
trap cleanup INT TERM

[ -f "$LOG" ] && [ "$(wc -c < "$LOG")" -gt "$MAXLOG" ] && : > "$LOG"
log "started (port $PORT); the transport log is $TLOG"
rm -f "$DROP" "$DROP.new"               # a word left by a watcher that did not stop cleanly (Restart=always): never for a new link
rm -f "$AAPHONE"; AAIP=""               # (version 13) the same: a phone of ours is marked again once it takes the connection
if [ "$BT_OFF" = 1 ]; then log "Bluetooth: off while a wireless session of ours runs, on again $BT_ON_DELAY s after its end (a phone on a cable changes nothing)"
else log "Bluetooth: left alone (BT_OFF=0 in the config)"; fi
if [ -e "$BTMARK" ]; then               # the watcher before switched it off and did not stop cleanly: whatever BT_OFF says now
    BT_MINE=1; bt_due "a watcher that did not stop cleanly had switched it off" 0; bt_tick
fi
if [ "$AP_AUTOSTART" = 0 ]; then log "hotspot at the start: left as the NAC has it (AP_AUTOSTART=0 in the config)"
elif [ ! -e "$APSTART" ]; then log "hotspot at the start: switched on as soon as the NAC's Wi-Fi is ready, if it is off$([ "$AP_AUTOSTART_CLIENT" = 1 ] && echo "; the NAC's client of a home network is switched off for it" || echo " and the NAC's client of a home network too")"; fi
if [ "$AP_RETURN" = 0 ] && [ "$AP_AUTOSTART" = 0 ]; then
    log "hotspot keeper: off (AP_RETURN=0 in the config)"
elif [ "$ROUNDS" = 0 ] || [ "${NACU_KEEPER:-0}" = 1 ]; then     # (a mock test of the main loop runs without it)
    ( trap - INT TERM; ap_keeper ) &
    KEEPER=$!
    if [ "$AP_RETURN" = 0 ]; then log "hotspot keeper: started (pid $KEEPER) for the hotspot at the start only (AP_RETURN=0 in the config)"; else
    if [ "$AP_RETURN_SERVICES" = 1 ]; then k_sv="the NAC's connection services that its restart of the Wi-Fi chip leaves stopped are started again (at most $AP_RETURN_MAX times)"
    else k_sv="the NAC's connection services are not started (AP_RETURN_SERVICES=0)"; fi
    log "hotspot keeper: started (pid $KEEPER) - a look every $AP_RETURN_STEP s; a hotspot lost with a restart of the Wi-Fi service is switched on again if the NAC does not bring it back itself (at most $AP_RETURN_MAX times); $k_sv"
    fi
fi
said_wait=""; round=0
while ! transport_in; do
    if [ -z "$AAPID" ]; then w="the Android Auto service does not run (yet)"
    else w="the transport is not in the Android Auto service - it gets there when the service starts (after the reboot that follows installing 02)"; fi
    [ "$said_wait" = "$w" ] || { log "waiting: $w"; said_wait=$w; }
    round=$((round + 1)); [ "$ROUNDS" -gt 0 ] && [ "$round" -ge "$ROUNDS" ] && cleanup
    sleep 10; bt_tick
done
log "the transport is in the Android Auto service (pid $AAPID) - watching the NAC's hotspot"
fw_on

up=0; hold=0; said=""; SEEN=""; KNOWN=""; TRIES=""; ENDED=""
SESSION_SEQ=""; SESSION_OWN=0           # the request of the running session; its transport dials by itself
GONE=0; DROPPED=""                      # clear answers without the session's phone; the request we told the transport about
QUICK=30                                # seconds after the end of a session ...
QUICKSTEP=2                             # ... in which its device is asked again every 2 s
while :; do
    round=$((round + 1))
    if [ $((round % 30)) = 0 ] && [ -f "$LOG" ] && [ "$(wc -c < "$LOG")" -gt "$MAXLOG" ]; then
        tail -n 500 "$LOG" > "$LOG.new" && mv -f "$LOG.new" "$LOG"
    fi
    bt_tick
    if ! transport_in; then
        log "the transport is not in the Android Auto service any more (the service restarted?) - waiting for it"
        up=0; LASTURL=""; SESSION_SEQ=""; DROPPED=""; GONE=0; rm -f "$DROP"
        BT_OURS=0; bt_due "the Android Auto service is gone, and with it the wireless session" 0; bt_tick
        while ! transport_in; do
            [ "$ROUNDS" -gt 0 ] && [ "$round" -ge "$ROUNDS" ] && cleanup
            round=$((round + 1)); sleep 10; bt_tick
        done
        log "the transport is back (pid $AAPID)"
    fi
    fw_on
    s=""; [ -n "$LASTURL" ] && s=$(cstate "$LASTURL")
    case "$s" in
    1|2)
        [ "$up" = 1 ] || { log "an Android Auto session is running"; up=1; }
        bt_look                                 # ours, or a phone on a cable? (the state alone does not tell)
        # is the session's phone still in the hotspot? (only with a transport that dials by itself)
        if [ "$SESSION_OWN" = 1 ] && [ -n "$KNOWN" ] && [ -n "$SESSION_SEQ" ] && [ "$DROPPED" != "$SESSION_SEQ" ]; then
            ap_state "$KNOWN"; as=$?
            if [ "$as" = 1 ]; then              # not in the list: once more, half a second later
                usleep 500000
                ap_state "$KNOWN"; as=$?
            fi
            case "$as" in
            0) GONE=0 ;;
            1|3) GONE=1 ;;
            esac                                # 2: no clear answer - nothing is counted
            if [ "$GONE" = 1 ]; then
                printf '%s\n' "$SESSION_SEQ" > "$DROP.new" && mv -f "$DROP.new" "$DROP"
                DROPPED=$SESSION_SEQ; GONE=0
                if [ "$as" = 3 ]; then log "the NAC's hotspot is off - the transport is told to end the session at once (as with a pulled cable)"
                else log "the session's phone has left the NAC's hotspot - the transport is told to end the session at once (as with a pulled cable)"; fi
            fi
        fi ;;
    *)
        if [ "$up" = 1 ]; then
            up=0; hold=$(( $(now) + 2 )); TRIES=""; ENDED=$(now)
            SESSION_SEQ=""; DROPPED=""; GONE=0; rm -f "$DROP"
            log "the session has ended - looking again in a moment"
            if [ "$BT_OURS" = 1 ]; then
                BT_OURS=0; bt_due "$BT_ON_DELAY s after the end of the wireless session" $((BT_ON_DELAY + 1)); bt_tick
            fi
        fi
        if ! nac_started; then
            :                                   # the NAC is still starting: nobody is asked anything
        elif busy_other; then
            [ "$said" = cable ] || { log "the service has another phone (on a cable?) - leaving it alone"; said=cable; }
        elif [ "$(now)" -ge "$hold" ]; then
            [ "$said" = cable ] && said=""
            ST=$(stations | tr '\n' ' ')
            n=0; for ip in $ST; do n=$((n + 1)); done
            NEW=""
            for ip in $ST; do in_list "$ip" $SEEN || NEW="$NEW $ip"; done
            gone=0; for ip in $SEEN; do in_list "$ip" $ST || gone=1; done
            if [ -n "$NEW" ] || [ "$gone" = 1 ]; then
                log "devices in the NAC's hotspot: $n"
                TRIES=""                            # somebody came or went: everybody is asked afresh
            fi
            SEEN=$ST
            # (version 13) the phone that answered our transport: still in the hotspot? (an empty
            # list may be no answer at all - then the hotspot is asked about that phone)
            if [ -n "$AAIP" ] && ! in_list "$AAIP" $ST; then
                if [ -n "$ST" ]; then aa_mark_off "it has left"
                else
                    ap_state "$AAIP"
                    case $? in 1) aa_mark_off "it has left" ;; 3) aa_mark_off "the hotspot is off" ;; esac
                fi
            fi
            # the order: the device of the last session, the new ones, the rest (each once)
            ORDER=""
            if [ -n "$KNOWN" ] && in_list "$KNOWN" $ST; then ORDER=$KNOWN; fi
            for ip in $NEW $ST; do in_list "$ip" $ORDER || ORDER="$ORDER $ip"; done
            k=0
            for ip in $ORDER; do
                k=$((k + 1))
                tg=$(tries_get "$ip"); fl=${tg% *}; nx=${tg#* }
                [ "$(now)" -lt "$nx" ] && continue
                fw_on
                try_one "$ip"; r=$?
                case "$r" in 0|2|6) aa_mark_on "$ip" ;; esac    # (version 13) it took our connection
                if [ "$r" = 0 ]; then
                    log "device $k of $n took the connection - Android Auto is starting"
                    up=1; KNOWN=$ip; TRIES=""
                    bt_look
                    break
                fi
                fl=$((fl + 1))
                case "$r" in
                1) [ "$fl" = 1 ] && log "device $k of $n: nobody answers on port $PORT (no head unit server there) - asked again from time to time" ;;
                2) log "device $k of $n: a session started and ended again (try $fl) - see $TLOG" ;;
                4) [ "$fl" = 1 ] && log "device $k of $n: our transport did not answer the request in 6 s - is its thread stuck? (see $TLOG)" ;;
                5) [ "$fl" = 1 ] && log "device $k of $n: our transport still shows the device of an earlier request - asked again later" ;;
                6) log "device $k of $n: the phone took the connection, but the service did not start it in $((to_t / 2)) s (asked $to_ask times) - given up; the unused connection is closed, and the phone may stay silent now: if Android Auto does not come, restart the head unit server on the phone" ;;
                *) [ "$fl" = 1 ] && log "device $k of $n: the service did not look for our device - is it busy?" ;;
                esac
                case "$fl" in 1|2) d=6 ;; 3|4) d=9 ;; 5) d=21 ;; *) d=30 ;; esac
                # right after its session ended, the same device is asked again every
                # QUICKSTEP seconds (bench 22.11: the NAC's Wi-Fi bus hung for 10 s, the
                # phone was there again the moment it ended)
                if [ "$ip" = "$KNOWN" ] && [ -n "$ENDED" ] && [ $(( $(now) - ENDED )) -le "$QUICK" ]; then
                    d=$QUICKSTEP
                fi
                tries_set "$ip" "$fl" $(( $(now) + d ))
                # and on to the next device at once
            done
        fi ;;
    esac
    [ "$ROUNDS" -gt 0 ] && [ "$round" -ge "$ROUNDS" ] && cleanup
    # every second only while it looks at the hotspot for a session of ours (a transport that dials by itself)
    if [ "$up" = 1 ] && [ "$SESSION_OWN" = 1 ]; then sleep "$STICK"; else sleep "$TICK"; fi
done
