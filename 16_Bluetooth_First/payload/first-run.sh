#!/bin/sh
# 16 Bluetooth First: the program of nacu16-first.service.   sh first-run.sh [--clean]
# The NAC gets its certificate for CarPlay over the iPhone's Bluetooth talk. After a start of the NAC the iPhone may open CarPlay
# over the hotspot some seconds before that talk is there: the session ends, and the iPhone does not try again (the car, 27.12).
# So a chain of our own (NACU16) stands before the firewall rules of feature 02 while there is no hotspot, and until the talk is
# there or WAIT_BT seconds have gone by. It drops what 02 opens for CarPlay (unifi1, ports 1024-65535 both ways) and nothing else:
# not the port of Android Auto, not a cable, not the internet, not ssh. No file of 02 is read but its log-free mark of a hotspot
# that is up (/tmp/nacu02-cpw.wifi: only whether it exists) and the port in its config. However this program ends, the chain goes.
# The NAC restarts itself when the stock rules cannot be loaded at the start: this program waits until they are (iptables.service),
# and changes the firewall in one step each time (iptables-restore), only when a hotspot comes or goes.
# Log: /tmp/nacu16-first.log, states only.    NACU_ROOT, NACU_TMP, NACU_LOOPS, NACU_EACH: only for tests on a PC.
R=${NACU_ROOT:-}; T=${NACU_TMP:-/tmp}; D=$R/opt/nac-unchained/features/16-bluetooth-first; D2=$R/opt/nac-unchained/features/02-wireless-aa
L=$T/nacu16-first.log; C=NACU16
MARK=$T/nacu02-cpw.wifi; AA=$T/nacu02-aa-phone; ipt() { iptables -w "$@" 2>/dev/null; }
clean() {
    for d in "INPUT -i" "OUTPUT -o"; do k=0; while [ $k -lt 5 ] && ipt -D $d unifi1 -j $C; do k=$((k + 1)); done; done
    ipt -F $C; ipt -X $C; ! ipt -n -L $C > /dev/null; }
loaded() { systemctl is-active iptables.service > /dev/null 2>&1; }
[ "$1" = --clean ] && { loaded || exit 0; clean; exit; }        # not loaded yet: ours cannot be there, and nobody is disturbed
log() { [ -f "$L" ] && [ "$(wc -c < "$L")" -gt 32768 ] && tail -n 100 "$L" > "$L.new" && mv -f "$L.new" "$L"; echo "$(cut -d. -f1 "$R/proc/uptime") s: $*" >> "$L"; }
num() { sed -n "s/^$1=\([0-9][0-9]*\)[[:space:]]*\$/\1/p" "$2" 2>/dev/null | tail -n 1; }
W=$(num WAIT_BT "$D/config"); W=${W:-90}; Y=$(num RETRY "$D/config"); Y=${Y:-15}; P=$(num PORT "$D2/config"); P=${P:-5277}
trap 'clean; exit 0' TERM INT; trap '' HUP
if grep -q '^CP_BT_FIRST=' "$D2/wireless-cp-run.sh" 2>/dev/null; then log "this 02 waits for Bluetooth itself: nothing to do"; W=0; fi
if [ "$W" = 0 ]; then loaded && clean; while :; do [ -n "$NACU_LOOPS" ] && exit 0; sleep 3600 & wait $!; done; fi
now() { read -r n_ x_ < "$R/proc/uptime"; echo "${n_%%.*}"; }
# is CarPlay's receiver (TCP 7000) connected?
session() { awk '$1 != "sl" { n = split($2, a, ":"); if (a[n] == "1B58" && $4 == "01") f = 1 } END { exit !f }' "$R/proc/net/tcp" "$R/proc/net/tcp6" 2>/dev/null; }
talk() {        # the ipod-player of the iPhone's Bluetooth runs
    for q in "$R"/proc/[0-9]*; do
        c_=; { read -r c_ < "$q/comm"; } 2>/dev/null; [ "$c_" = ipod-player ] || continue
        tr '\000' '\n' < "$q/cmdline" 2>/dev/null | awk 'p == "-u" && $0 == "cea_iap_comm" { f = 1 } { p = $0 } END { exit !f }' && return 0
    done; return 1; }
device() { awk 'NR > 1 && $3 == "0x2" && $6 == "unifi1" { f = 1 } END { exit !f }' "$R/proc/net/arp" 2>/dev/null; }
route() { while read -r r_ x_; do [ "$r_" = unifi1 ] && return 0; done < "$R/proc/net/route"; return 1; } 2>/dev/null
first() { ipt -S "$1" 1 | grep -q -- "-j $C\$"; }                  # is our chain the first rule there?
shut() {        # the chain and the two ways into it, in one step
    open=0; [ "$1" = again ] && first INPUT && first OUTPUT && return
    clean; printf '%s\n' '*filter' ":$C - [0:0]" "-A $C -p tcp --dport $P -j RETURN" "-A $C -p tcp --sport $P -j RETURN" \
        "-A $C -p tcp --sport 1024:65535 --dport 1024:65535 -j DROP" "-A $C -p udp --sport 1024:65535 --dport 1024:65535 -j DROP" \
        "-I INPUT 1 -i unifi1 -j $C" "-I OUTPUT 1 -o unifi1 -j $C" COMMIT | iptables-restore --noflush 2>/dev/null
    first INPUT && first OUTPUT && return; clean; open=1; log "!! the firewall does not take our chain: CarPlay is not held back"; }
let_in() {      # WHY
    open=1; printf '%s\n' '*filter' "-D INPUT -i unifi1 -j $C" "-D OUTPUT -o unifi1 -j $C" "-F $C" "-X $C" COMMIT | iptables-restore --noflush 2>/dev/null || clean || clean || log "!! our chain could not be taken away"
    log "$1 - CarPlay is open on the hotspot, $(($(now) - since)) s after it came up"; }
n=0; since=0; open=0; f=0; seen=0; watch=0; t=1
look() { if [ -n "$NACU_EACH" ]; then "$NACU_EACH" $n; else sleep "$1"; fi; n=$((n + 1)); [ -z "$NACU_LOOPS" ] || [ $n -lt "$NACU_LOOPS" ] || { clean; exit 0; }; }
until loaded; do look 2; done; look 3
if [ -e "$MARK" ]; then open=1; f=1; since=$(now); clean; log "started, a hotspot is up already: not held back"
else shut; log "started: CarPlay on the hotspot waits for the iPhone's Bluetooth talk, at most $W s"; fi
while :; do
    m=0; [ -e "$MARK" ] && m=1
    if [ $m = 1 ] && [ $f = 0 ]; then       # a hotspot has come up
        since=$(now); seen=0; watch=0
        if session; then [ $open = 1 ] || let_in "a CarPlay session runs"; else shut again; log "the hotspot is up"; fi
    elif [ $m = 0 ] && [ $f = 1 ]; then since=0; watch=0; shut; log "the hotspot is down"
    elif [ $m = 0 ] && [ $since = 0 ] && route; then since=$(now)       # 02 has no mark of it (its settings could not be read): the time runs all the same
    fi; f=$m; t=2
    if [ $open = 0 ] && [ $since != 0 ]; then
        t=1; s=$(($(now) - since)); if talk; then seen=$((seen + 1)); else seen=0; fi
        if [ $seen -ge 2 ]; then let_in "the iPhone talks over Bluetooth"; [ $s -lt 3 ] || [ "$Y" = 0 ] || watch=$(now)
        elif [ -e "$AA" ]; then let_in "a phone with Android Auto is here"
        elif [ $s -ge "$W" ]; then let_in "no Bluetooth talk"; fi
    elif [ $watch != 0 ]; then              # did CarPlay come after that?
        t=1; s=$(now)
        if session; then watch=0; log "CarPlay came $((s - since)) s after the hotspot"
        elif ! talk || [ -e "$AA" ] || [ $((s - watch)) -gt 90 ]; then watch=0
        elif [ $((s - watch)) -ge "$Y" ] && [ $((s - since)) -ge 30 ] && device; then
            watch=0; systemctl restart mdnsd.service > /dev/null 2>&1; log "no CarPlay $Y s later: Bonjour restarted once (rc $?), the NAC looks for the iPhone again"; fi
    fi
    look $t
done
