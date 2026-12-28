#!/bin/sh
# ============================================================================
# NAC UNCHAINED - 06 AA Proxy Cluster Map - installer (version 8, 26.12: the
# sizes of this car's three maps on the cluster, read once from the running
# navigation and written into the config as numbers; the question about the base
# shows the bases that are in the folder bases/ now; the settings of the maps
# have new names, a config of before stays and goes on working; version 7, 24.12:
# something in the settings that is not used is said at the end and is no failed
# installation; version 6, 22.12: every
# file, our keys too, is written whole or not at all, compared; version 5, 21.12: the
# iPhone's manoeuvres on the cluster's own navigation widget - libnacu06cpturns.so
# and the settings CARPLAY_TURNS, CARPLAY_TURNS_DELAY_MS; version 4, 13.12: the
# base - the look of the picture on the cluster, Base-Cirocco or Base-Visteon -
# is asked for or named; version 3, 04.12: the
# map of the iPhone on the cluster with CarPlay - libnacu06cpalt.so, the
# decoder nacu06-cpdec and the setting CARPLAY; version 2, 03.12: the
# maneuver hook libnacu06nav.so and the setting TURNS; version 1, 22.11)
# Run as root ON THE NAC, from the copied NAC_UNCHAINED folder:
#     sh 06_AA_Proxy_Cluster_Map/install.sh [base=NAME] [--reset] [--no-reboot]
# What it does: the phone draws a picture of its own for the instrument
# cluster (the navigation app's map with its maneuver card), and that picture
# goes on the cluster while Android Auto runs - on the cable, and with feature
# 02 also over Wi-Fi. Android Auto on the main screen stays as it is.
# The phone's maneuvers (arrow, distance, road; with Google Maps also lanes and
# the arrival line) go to the cluster's own navigation widget - TURNS in the
# config: 17 (the default), 15 or 0 (no maneuvers).
# With CarPlay the iPhone draws a second screen for the cluster (Apple Maps
# puts its map there), and that picture goes on the cluster the same way -
# CARPLAY in the config: 1 (the default) or 0 (CarPlay stays stock). A small
# library of ours in the CarPlay service offers the iPhone that screen and
# hands the pictures to a decoder of ours; CarPlay on the main screen stays as
# it is. With an iPhone on the cable its manoeuvres (arrow, distance, road, the
# arrival line) go to the cluster's own navigation widget too - CARPLAY_TURNS in
# the config: 1 (the default) or 0. A small library of ours in ipod-player (the
# NAC's program for an iPhone on the cable) asks the iPhone for its route.
# How: a library of ours in the Android Auto service stands between the service
# and the phone (two protected sessions instead of one) and adds the cluster
# display to what the NAC offers the phone; a decoder and a display program of
# ours show what the phone sends. Nothing of the car's own certificate or key
# is read, copied or written; the keys made here are our own.
# Safe to run again (update / repair). Keeps your edited config
# (/opt/nac-unchained/features/06-aa-cluster-map/config) and the keys made at
# the first installation. --reset puts the common settings of payload/config in
# place of the config (one that was edited is kept, as with a base, see below)
# and makes new keys.
# The base (a ready config for one car: the offsets and the cuts of the three
# maps, their sizes come from the NAC): run from a terminal the installer shows
# every *.config that is in the folder bases/ and asks which one. The list is
# that folder and nothing else: a file that is put there is in it, one that is
# taken away is not. The name is the name of the file, what is said of it stands
# in the file (its line "# CAR: ..."), the number is its place among the names.
# The answer is the number or the name; just Enter = the config that is installed
# stays (the first time: the common settings of payload/config, for a car that is
# not in the list). Without a terminal it does not ask and does as with just
# Enter. base=NAME (or --base NAME) names the base and nothing is asked: a number
# of the list or a name (CIROCCO-3008FL, base-cirocco-3008fl).
# install-all.sh asks the question itself, with the list of about.txt (ASK_1,
# ASK_2, ...; the bases as the package has them), and hands the answer over in
# NACU_FEATURE_ANSWER: a number is that of about.txt then, it means the name that
# stands there. A base that is chosen REPLACES the installed config; a config that
# is none of the bases as they are (edited by hand) is kept next to it as
# config.before-base.
# A config of a version before 18 (its maps are set by SRC_FULL, FULL_HEIGHT,
# SRC_WINDOW and EXTRA) stays with just Enter too and goes on working: one that
# was fitted by hand gives the very picture it gave; one that is a base of ours
# as we gave it is read as that base is now. A base that is chosen puts the new
# file in place.
# The size of the three maps on the cluster is a number of each car (800x354,
# 366x260 and 366x300 on the 3008, others elsewhere). The NAC's navigation has it
# in its memory: our display program reads it there (--car-sizes; it only reads).
# It is kept in the feature folder, car-sizes, and written into the config where
# SIZE_FULL, SIZE_WINDOW or SIZE_POPUP says auto, with a remark that tells so. A
# number without that remark, or one that was changed since, is the owner's and
# stays. When the numbers of the NAC are changed (a calibration telecoded), run
# this installer again: it puts the new ones in place of those it wrote.
# Independent of every other NAC UNCHAINED feature - except 04: 04 and 06 both
# draw on the cluster, so only one of them can be installed (the user's
# decision, 21.11). Uninstall 04 first.
# Needs a reboot at the end (--no-reboot: do not ask): our library gets into
# the Android Auto service - the hook into the navigation, the CarPlay
# library into the CarPlay service, the manoeuvre library into ipod-player's
# service mms-device-monitor - only when those services start.
# NACU_ROOT / NACU_TMP are only for tests on a PC (empty on the NAC);
# NACU06_ASK_BASE=1 makes the installer ask without a terminal (the tests).
# ============================================================================
R=${NACU_ROOT:-}
T=${NACU_TMP:-/tmp}
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/.." && pwd)
FEAT=$R/opt/nac-unchained/features/06-aa-cluster-map
BINS="libnacu06usb.so libnacu06dec.so nacu06-clustermap libnacu06nomap.so libnacu06nav.so libnacu06cpalt.so nacu06-cpdec libnacu06cpturns.so libnacu06cpname.so nacu06-view"
RESET=0; ASK=1; PICK=""; PICKED=0; WANT=0
for a in "$@"; do
    if [ "$WANT" = 1 ]; then PICK=$a; PICKED=1; WANT=0; continue; fi
    case "$a" in
        --reset) RESET=1 ;;
        --no-reboot) ASK=0 ;;
        --base) WANT=1 ;;
        --base=*|base=*) PICK=${a#*=}; PICKED=1 ;;
    esac
done

say() { echo "[NAC UNCHAINED/06] $*"; }
die() { echo "[NAC UNCHAINED/06] ERROR: $*" >&2; exit 1; }
copy_in() {     # copy_in FILE NAME: FILE of the package -> NAME of the feature folder, without Windows line endings (they
                # break shell scripts and units): whole or not at all - a cut one would run at the next boot
    ci_to=${FEAT:?}/$2
    cp "$1" "$ci_to.new" && sed -i 's/\r$//' "$ci_to.new" && sed 's/\r$//' "$1" | cmp -s - "$ci_to.new" &&
        mv -f "$ci_to.new" "$ci_to" || { rm -f "$ci_to.new"; die "cannot copy $2 (no room in /opt?)"; }
}
copy_bin() {    # copy_bin NAME: a program or a library of bin/ -> the feature folder: whole or not at all
    cb_to=${FEAT:?}/$1
    cp "$SRC/bin/$1" "$cb_to.new" && cmp -s "$SRC/bin/$1" "$cb_to.new" && mv -f "$cb_to.new" "$cb_to" ||
        { rm -f "$cb_to.new"; die "cannot copy $1 (no room in /opt?)"; }
}
findcmd() {     # NAME -> its full path; $PATH first, then the NAC's own PATH ("command -v" does not exist in the NAC's shell)
    findcmd_ifs=$IFS; IFS=:
    for findcmd_dir in $PATH /bin /usr/bin /sbin /usr/sbin; do
        if [ -n "$findcmd_dir" ] && [ -f "$findcmd_dir/$1" ] && [ -x "$findcmd_dir/$1" ]; then
            IFS=$findcmd_ifs; echo "$findcmd_dir/$1"; return 0
        fi
    done
    IFS=$findcmd_ifs
    return 1
}
car_sizes() {   # the sizes of this car's maps on the cluster -> car-sizes in the feature folder; not read: no failure, what is there stays
    cz_to=${FEAT:?}/car-sizes
    cz_said=$("$FEAT/nacu06-clustermap" --car-sizes 2>&1); cz_rc=$?
    case "$cz_rc:$cz_said" in
        "0:window "*" popup "*" full "*)
            if echo "$cz_said" > "$cz_to.new" && [ "$(cat "$cz_to.new")" = "$cz_said" ] && chmod 644 "$cz_to.new" && mv -f "$cz_to.new" "$cz_to"; then
                say "the sizes of this car's maps on the cluster, read from the NAC's navigation: $cz_said"
                return 0
            fi
            rm -f "$cz_to.new"; cz_said="cannot write $cz_to (no room in /opt?)" ;;
    esac
    say "the sizes of this car's maps on the cluster are not read from the NAC's navigation: $(printf '%s\n' "$cz_said" | head -n 1)"
    if [ -s "$cz_to" ]; then say "  those of an earlier installation stay: $(cat "$cz_to")"
    else say "  the maps are made as for the 3008 (800x354, 366x260, 366x300); run install.sh again when the NAC has fully started"; fi
}
sizes_auto() {  # CONFIG -> stdout: that config with auto again where sizes_in wrote the number and nobody has changed it since
    sa_s="s/x/x/"
    for sa_n in SIZE_FULL SIZE_WINDOW SIZE_POPUP; do
        sa_v=$(sed -n "s/^$sa_n=.*  # auto: \([0-9]*,[0-9]*\) - .*/\1/p" "$1" | head -n 1)
        [ -z "$sa_v" ] || sa_s="$sa_s;s/^$sa_n=$sa_v  *# auto: $sa_v - .*/$sa_n=auto/"
    done
    sed "$sa_s" "$1"
}
sizes_in() {    # auto in the sizes of the config -> the numbers it stands for on this NAC, in the display program's own words. Not known
                # or not written: auto stays, the maps are the same
    si_f=${FEAT:?}/config
    [ -s "$FEAT/car-sizes" ] || return 0
    si_l=$("$FEAT/nacu06-clustermap" --auto --car-file "$FEAT/car-sizes" SIZE_FULL=auto SIZE_WINDOW=auto SIZE_POPUP=auto --layout 2>/dev/null) || return 0
    si_s="s/x/x/"
    for si_n in SIZE_FULL SIZE_WINDOW SIZE_POPUP; do
        si_v=$(printf '%s\n' "$si_l" | sed -n "s/.* -> $si_n=\([0-9]*,[0-9]*\) (auto: .*/\1/p" | head -n 1)
        case "$si_l" in
            *"-> $si_n=$si_v (auto: the NAC names it)"*) si_w="this NAC names it" ;;
            *"-> $si_n=$si_v (auto: as on the 3008 - the NAC names no size "*) si_w="as on the 3008, this NAC names no size" ;;
            *) continue ;;
        esac
        si_s="$si_s;s/^$si_n=auto[[:space:]]*\$/$si_n=$si_v   # auto: $si_v - $si_w/"
    done
    sizes_auto "$si_f" | sed "$si_s" > "$si_f.new"
    if cmp -s "$si_f" "$si_f.new"; then rm -f "$si_f.new"; return 0; fi
    # whole or not at all: as many lines as before, and with auto in the place of these numbers the very same text
    if [ -s "$si_f.new" ] && [ "$(wc -l < "$si_f.new")" = "$(wc -l < "$si_f")" ] && [ "$(sizes_auto "$si_f.new")" = "$(sizes_auto "$si_f")" ] &&
            chmod 644 "$si_f.new" && sync && mv -f "$si_f.new" "$si_f"; then
        say "the sizes are in $si_f as numbers now: $(sed -n 's/^\(SIZE_[A-Z]*=[0-9,]*\)  *# auto: .*/\1/p' "$si_f" | tr '\n' ' ')"
    else
        rm -f "$si_f.new"
        say "the sizes could not be written into $si_f (no room in /opt?): it stays as it was; auto in it means the same sizes"
    fi
}
base_list() {   # the bases: every *.config that is in the folder bases/ now, in the order of the names, a line for each:
                # NUMBER|FILE|NAME - what it is. The name is that of the file, what it is stands in the file ("# CAR: ...")
    bl_i=0
    for bl_f in "$HERE"/bases/*.config; do
        [ -f "$bl_f" ] || continue
        bl_i=$((bl_i + 1)); bl_n=${bl_f##*/}; bl_n=${bl_n%.config}
        bl_w=$(sed -n 's/\r$//;s/^# CAR: *//p' "$bl_f" | head -n 1)
        printf '%s|%s|%s%s\n' "$bl_i" "$bl_f" "$(printf '%s\n' "${bl_n#base-}" | tr 'a-z' 'A-Z')" "${bl_w:+ - $bl_w}"
    done
}
plain() {       # WORD -> small letters, without blanks and all that is not ASCII (over telnet a carriage return comes along)
    printf '%s\n' "$1" | sed 's/[^!-~]//g' | tr 'A-Z' 'a-z'
}
base_file() {   # the answer as it was typed, a number of that list or a name (CIROCCO-508, base-cirocco-508) -> the file of
                # the base; 1 = there is no such base. The number goes before a name that looks like one
    bf_a=$(plain "$1"); bf_a=${bf_a%.config}; bf_a=${bf_a#base-}; bf_i=0; bf_r=""
    for bf_f in "$HERE"/bases/*.config; do
        [ -f "$bf_f" ] || continue
        bf_i=$((bf_i + 1))
        if [ "$bf_a" = "$bf_i" ]; then bf_r=$bf_f; break; fi
        bf_n=$(plain "${bf_f##*/}"); bf_n=${bf_n%.config}
        if [ "$bf_a" = "${bf_n#base-}" ] && [ -z "$bf_r" ]; then bf_r=$bf_f; fi
    done
    [ -n "$bf_a" ] && [ -n "$bf_r" ] && printf '%s\n' "$bf_r"
}
show_bases() {  # the list as it is seen: the number, the name, what it is
    base_list | while IFS='|' read -r sb_n sb_f sb_w; do printf '  %2s = %s\n' "$sb_n" "$sb_w"; done
}
no_base() {     # ANSWER [where it comes from]: there is no such base - those that are there, and out
    echo "[NAC UNCHAINED/06] these bases are there (the number or the name names one):" >&2
    show_bases >&2
    die "there is no base \"$1\"${2:+ ($2)} - nothing was changed"
}
makekeys() {    # DIR: our own authority and the key for our certificate, with the NAC's openssl command
    mk_d=$1
    OSSL=$(findcmd openssl) || { say "!! there is no openssl command here - the keys cannot be made"; return 1; }
    mk_tmp=$T/nacu06-install.$$
    rm -rf "$mk_tmp"; mkdir -p "$mk_tmp" || return 1
    # the certificate of the authority must say that it is one, or OpenSSL does not accept what it signs
    printf '[req]\ndistinguished_name = dn\nprompt = no\n[dn]\nO = NAC UNCHAINED\nCN = 06 link authority\n[v3_ca]\nbasicConstraints = critical,CA:TRUE\nsubjectKeyIdentifier = hash\n' > "$mk_tmp/cnf" || return 1
    say "making our own keys with $OSSL (two 2048-bit keys - up to half a minute)..."
    RANDFILE=$mk_tmp/rnd "$OSSL" req -x509 -newkey rsa:2048 -nodes -sha256 -days 3650 -config "$mk_tmp/cnf" -extensions v3_ca \
        -keyout "$mk_tmp/nacu06-ca.key" -out "$mk_tmp/nacu06-ca.crt" > "$mk_tmp/out" 2>&1 &&
    RANDFILE=$mk_tmp/rnd "$OSSL" genrsa -out "$mk_tmp/nacu06-leaf.key" 2048 >> "$mk_tmp/out" 2>&1
    mk_rc=$?
    if [ "$mk_rc" != 0 ] || [ ! -s "$mk_tmp/nacu06-ca.crt" ] || [ ! -s "$mk_tmp/nacu06-ca.key" ] || [ ! -s "$mk_tmp/nacu06-leaf.key" ]; then
        say "!! the openssl command could not make the keys:"
        tail -n 6 "$mk_tmp/out" 2>/dev/null | sed 's/^/   /'
        rm -rf "$mk_tmp"
        return 1
    fi
    # all three whole, and together (they belong to one another): a cut key would be "kept" by every later installation.
    # The Android Auto service does not run as root and must read them; they are keys of this feature only
    mk_n=${mk_d:?}.new
    rm -rf "$mk_n"; mkdir -p "$mk_n"
    for mk_k in nacu06-ca.crt nacu06-ca.key nacu06-leaf.key; do
        [ "$mk_rc" = 0 ] && cp "$mk_tmp/$mk_k" "$mk_n/$mk_k" && cmp -s "$mk_tmp/$mk_k" "$mk_n/$mk_k" && chmod 644 "$mk_n/$mk_k" || mk_rc=1
    done
    rm -rf "$mk_tmp"
    [ "$mk_rc" = 0 ] && chmod 755 "$mk_n" && sync && rm -rf "${mk_d:?}" && mv "$mk_n" "$mk_d" ||
        { rm -rf "$mk_n"; say "!! our keys could not be written to $mk_d (no room in /opt?)"; return 1; }
    say "our keys are in $mk_d ($("$OSSL" version 2>&1 | head -n 1))"
    return 0
}

[ -n "$R" ] || [ "$(id -u)" = 0 ] || die "run as root"
# bin/ and payload/ of this folder may be packed into pack.bin (a file an owner may change or replace lies next to
# it): then they are opened into a folder in the RAM, which goes when this script ends (_framework/open.sh), and $SRC is
# that folder. Without pack.bin $SRC is this folder itself
SRC=$HERE
if [ -f "$HERE/pack.bin" ]; then
    [ -f "$ROOT/_framework/open.sh" ] || die "_framework/open.sh not found - copy the whole NAC_UNCHAINED folder"
    . "$ROOT/_framework/open.sh"
    nacu_open "$HERE" || die "$NACU_OPEN_WHY. Nothing installed."
fi
[ -f "$SRC/payload/feature-apply.sh" ] && [ -f "$SRC/payload/cluster-run.sh" ] || die "payload/ not found next to install.sh"
for b in $BINS; do
    [ -f "$SRC/bin/$b" ] || die "bin/$b missing"
done
[ "$WANT" = 0 ] || die "--base needs a name after it (cirocco-3008 for example) - nothing was changed"
[ -f "$ROOT/_framework/install-framework.sh" ] && [ -f "$ROOT/_framework/preload-sync.sh" ] ||
    die "_framework/ (with preload-sync.sh) not found - copy the whole NAC_UNCHAINED folder"
grep -q 'preload-order' "$ROOT/_framework/preload-sync.sh" ||
    die "_framework/preload-sync.sh is older than its version 2 (no order of the parts) - copy the whole current NAC_UNCHAINED folder"
[ -f "$R/usr/bin/conn_AndroidAutoProjection.out" ] && [ -f "$R/etc/systemd/system/oip-pi-androidauto.service" ] ||
    die "Android Auto service not found on this NAC"
# 04 and 06 are alternatives for the cluster (user's decision 21.11): both draw on it,
# so only one of them may be installed - the one exception to the independence rule
for f4 in "$R"/opt/nac-unchained/features/04-*; do
    [ -d "$f4" ] || continue
    say "!! feature 04 (${f4##*/}) is installed: 04 and 06 both draw on the cluster, only one of them can be installed."
    say "!! Uninstall 04 first (sh 04_Cluster_Nav_From_Phone/uninstall.sh) if you want 06 instead - nothing was changed."
    exit 1
done
# a bench test of 06 that is still running would fight with the installed feature until the reboot
for td in "$R/run/systemd/system/oip-pi-androidauto.service.d/zz-nacu06-usb.conf" "$R/run/systemd/system/oip-pi-androidauto.service.d/zz-nacu06-gate.conf" \
          "$R/run/systemd/system/oip-pi-androidauto.service.d/zz-nacu06-probe.conf" "$R/run/systemd/system/navapp.service.d/zz-nacu06-nomap-test.conf"; do
    [ -f "$td" ] || continue
    say "!! a bench test of 06 is running (${td##*/}) - stop it first (cable-try.sh stop / link-try.sh stop / probe.sh stop / nomap-try.sh stop). Nothing was changed."
    exit 1
done
# ... and so would the bench probe of the CarPlay map: its drop-in in /run comes after the shared list
# (the CarPlay service would load the probe's copy of the library), its decoder holds the socket ours needs
for td in "$R/run/systemd/system/oip-pi-dipo.service.d/zzz-nacu06-cpalt.conf" "$T/nacu06-cpdec.on"; do
    [ -f "$td" ] || continue
    say "!! the bench probe of the CarPlay map is running (${td##*/}) - stop it first (cpalt-try.sh stop, then cpdec-try.sh stop; iPhone unplugged). Nothing was changed."
    exit 1
done
# ... and so would the bench probe of the CarPlay manoeuvres: its drop-ins in /run come after the shared lists
# (two libraries would step into ipod-player)
for td in "$R/run/systemd/system/mms-device-monitor.service.d/zzz-nacu06-cprg.conf" "$R/run/systemd/system/mms.service.d/zzz-nacu06-cprg.conf"; do
    [ -f "$td" ] || continue
    say "!! the bench probe of the CarPlay manoeuvres is running (${td#$R/run/systemd/system/}) - stop it first (cprg-try.sh stop; iPhone unplugged). Nothing was changed."
    exit 1
done

# which firmware this NAC runs: shown, and the yes asked (run by install-all.sh: only checked against
# the version that got the yes there) - _framework/fw-detect.sh. Nothing is written before this.
[ -f "$ROOT/_framework/fw-detect.sh" ] || die "_framework/fw-detect.sh not found - copy the whole current NAC_UNCHAINED folder"
. "$ROOT/_framework/fw-detect.sh"
fw_confirm 06 "$ROOT" 06 || exit 1

# Which base becomes the config: the one named on the command line; else the answer install-all.sh
# hands over; else the question here (with a terminal; NACU06_ASK_BASE=1: without one too, for the
# tests); else none - the installed config stays (the first time: payload/config, the common settings)
BASEFILE=""
if [ "$PICKED" = 1 ]; then
    BASEFILE=$(base_file "$PICK") || no_base "$PICK"
elif [ -n "${NACU_FEATURE_ANSWER:-}" ]; then
    ans=$(plain "$NACU_FEATURE_ANSWER")     # a number of the list in about.txt: the name that stands there, whatever is in bases/ now
    case "$ans" in *[!0-9]*) ;; *) ans=$(sed -n "s/^ASK_$ans=\([!-~]*\).*/\1/p" "$HERE/about.txt" 2>/dev/null | head -n 1) ;; esac
    BASEFILE=$(base_file "$ans") || no_base "${ans:-$NACU_FEATURE_ANSWER}" "the answer handed over in NACU_FEATURE_ANSWER"
elif [ -t 0 ] || [ "${NACU06_ASK_BASE:-0}" = 1 ]; then
    [ -n "$(base_list)" ] || die "there is no base in $HERE/bases - copy the whole folder. Nothing was changed."
    KEEP=0
    [ "$RESET" = 0 ] && [ -f "$FEAT/config" ] && grep -q '^CONFIG_VERSION=[23]' "$FEAT/config" && KEEP=1
    echo
    say "Which base fits the car? It sets the offsets and the cuts of the maps;"
    say "the sizes of the maps are read from the NAC itself."
    show_bases
    if [ "$KEEP" = 1 ]; then
        echo "  just Enter = the settings that are installed now stay"
    else
        echo "  just Enter = the common settings, for a car that is not in this list"
    fi
    while :; do
        printf '[NAC UNCHAINED/06] The number of the base, or just Enter: '
        ans=""
        if read -r ans || [ -n "$ans" ]; then
            ans=$(printf '%s\n' "$ans" | sed 's/[^!-~]//g')      # over telnet the answer may arrive with a carriage return
        else
            echo                                                 # the end of the input: as just Enter
        fi
        [ -n "$ans" ] || break
        if BASEFILE=$(base_file "$ans"); then break; fi
        BASEFILE=""; say "not a base of this list: $ans"
    done
fi

# from here on it writes: a dropped telnet or SSH link must not cut it in the middle (_framework/hold.sh)
nacu_show() { :; }
if [ -f "$ROOT/_framework/hold.sh" ]; then . "$ROOT/_framework/hold.sh"; nacu_hold 06-install; fi

# --reset without a base: the common settings, put in place the same way - the owner's own ones are kept
WHAT="the base ${BASEFILE##*/}"
if [ -z "$BASEFILE" ] && [ "$RESET" = 1 ] && [ -f "$FEAT/config" ]; then BASEFILE=$SRC/payload/config; WHAT="the common settings"; fi

sh "$ROOT/_framework/install-framework.sh" || die "framework install failed"

mkdir -p "$FEAT" || die "cannot make $FEAT"
for f in "$SRC"/payload/*; do
    n=$(basename "$f")
    [ "$n" = config ] && [ -n "$BASEFILE" ] && continue      # a base was chosen: it becomes the config, below
    if [ "$n" = config ] && [ -f "$FEAT/config" ]; then
        if grep -q '^CONFIG_VERSION=[23]' "$FEAT/config"; then
            say "keeping your existing $FEAT/config (use --reset for the common settings)"; continue
        fi
        say "your $FEAT/config is from another version - replacing it"
    fi
    if [ "$n" = carplay-view ] && [ -f "$FEAT/$n" ] && ! sed 's/\r$//' "$f" | cmp -s - "$FEAT/$n"; then     # the places of the car marker, perhaps with numbers of yours
        cp "$FEAT/$n" "$FEAT/$n.before.new" && cmp -s "$FEAT/$n" "$FEAT/$n.before.new" && mv -f "$FEAT/$n.before.new" "$FEAT/$n.before" || { rm -f "$FEAT/$n.before.new"; die "cannot keep your $n (no room in /opt?)"; }
        say "your $n is kept as $FEAT/$n.before"
    fi
    copy_in "$f" "$n"
done
# the two earlier CARPLAY_PICTURE lines of FORK-508-WIDE belong to the carplay-view of before: with the new one goes the line of now
if [ -z "$BASEFILE" ] && grep -qE '^CARPLAY_PICTURE="w=(1200 h=560 inset_top=80 inset_bottom=46 inset_left=80|1280 h=592 inset_top=80 inset_bottom=78 inset_left=160) inset_right=240"$' "$FEAT/config"; then
    wide=$(sed -n 's/\r$//; /^CARPLAY_PICTURE=/p' "$HERE/bases/fork-508-wide.config")
    [ -n "$wide" ] && sed "s|^CARPLAY_PICTURE=.*|$wide|" "$FEAT/config" > "$FEAT/config.new" && grep -qxF "$wide" "$FEAT/config.new" && mv -f "$FEAT/config.new" "$FEAT/config" ||
        { rm -f "${FEAT:?}/config.new"; die "cannot bring CARPLAY_PICTURE up to date (no room in /opt?)"; }
    say "CARPLAY_PICTURE is now that of the new FORK-508-WIDE, your other settings stay"
fi
if [ -n "$BASEFILE" ]; then
    # the chosen base becomes the config. A config that is none of the bases as they are
    # (edited by hand, or of an older package) is kept next to it first
    cp "$BASEFILE" "$FEAT/config.new" && sed -i 's/\r$//' "$FEAT/config.new" && sed 's/\r$//' "$BASEFILE" | cmp -s - "$FEAT/config.new" ||
        { rm -f "${FEAT:?}/config.new"; die "cannot copy ${BASEFILE##*/} (no room in /opt?)"; }
    if [ -f "$FEAT/config" ] && ! cmp -s "$FEAT/config" "$FEAT/config.new"; then
        OURS=0
        for b in "$HERE"/bases/*.config "$SRC/payload/config"; do      # the numbers this installer wrote for auto are not the owner's
            sizes_auto "$FEAT/config" | cmp -s - "$b" && OURS=1
        done
        if [ "$OURS" = 0 ]; then
            KEPT=${FEAT:?}/config.before-base
            cp "$FEAT/config" "$KEPT.new" && cmp -s "$FEAT/config" "$KEPT.new" && sync && mv -f "$KEPT.new" "$KEPT" && sync ||
                { rm -f "$KEPT.new" "${FEAT:?}/config.new"; die "cannot keep your config as config.before-base (no room in /opt?) - your settings stay as they were"; }
            say "your settings so far are kept as $FEAT/config.before-base"
        fi
    fi
    mv -f "$FEAT/config.new" "$FEAT/config" || die "cannot write $FEAT/config"
    say "the settings are now $WHAT of the package ($FEAT/config)"
fi
for b in $BINS; do
    copy_bin "$b"
done
# the Android Auto service (user conaap) must read our library, the navigation
# (user stdOVIPuser) its hook, the CarPlay service (user concedc) its library
# and mms-device-monitor with its ipod-player the manoeuvre library; the programs
# run from here
chmod 755 "$FEAT" "$FEAT/feature-apply.sh" "$FEAT/cluster-run.sh" "$FEAT/libnacu06usb.so" "$FEAT/libnacu06dec.so" \
    "$FEAT/nacu06-clustermap" "$FEAT/libnacu06nomap.so" "$FEAT/libnacu06nav.so" "$FEAT/libnacu06cpalt.so" "$FEAT/nacu06-cpdec" \
    "$FEAT/libnacu06cpturns.so" "$FEAT/libnacu06cpname.so" "$FEAT/nacu06-view"
# the drop-in for the navigation is written by feature-apply.sh since its version 4: the file of version 1 is not used
rm -f "$FEAT/nacu06-nomap.conf"
rm -f "$FEAT/DISABLED"
say "feature files copied to $FEAT"

car_sizes
sizes_in

if [ "$RESET" = 1 ] || [ ! -s "$FEAT/keys/nacu06-ca.crt" ] || [ ! -s "$FEAT/keys/nacu06-ca.key" ] || [ ! -s "$FEAT/keys/nacu06-leaf.key" ]; then
    makekeys "$FEAT/keys" || say "!! without our keys Android Auto works as stock, with no cluster picture"
else
    say "keeping the keys made at an earlier installation ($FEAT/keys; --reset makes new ones)"
fi

sh "$FEAT/feature-apply.sh"; rc=$?
systemctl daemon-reload
sync
sh "$FEAT/feature-apply.sh" --status

if [ "$rc" != 0 ] && [ "$rc" != 2 ]; then     # 2: only something in the config is not used - said at the end
    say "!! NOT INSTALLED COMPLETELY - see the lines with !! above."
    say "!! Send this whole output. Undo the rest: sh 06_AA_Proxy_Cluster_Map/uninstall.sh"
    exit 1
fi
say "done. A REBOOT is needed: our library gets into the Android Auto service when it starts,"
say "and the hooks (no \"Area not mapped\" over our picture; the maneuvers) into the navigation when it starts,"
say "and the CarPlay library into the CarPlay service when it starts (CARPLAY in the config: 1 or 0),"
say "and the CarPlay manoeuvre library into ipod-player's service when it starts (CARPLAY_TURNS: 1 or 0)."
say "after the reboot: connect the phone, start Android Auto and a route in a navigation app:"
say "its picture for the cluster goes on the instrument cluster (in a view with a map),"
say "its maneuvers on the cluster's own navigation widget (TURNS in the config: 17, 15 or 0)."
say "With an iPhone: start CarPlay and Apple Maps - its map goes on the instrument cluster the same way;"
say "with the iPhone on the cable its maneuvers go on the cluster's own navigation widget (CARPLAY_TURNS)."
say "Logs: /tmp/nacu06-usb.log, /tmp/nacu06-dec.log, /tmp/nacu06-clustermap.log, /tmp/nacu06-nav.log,"
say "      /tmp/nacu06-cpalt.log, /tmp/nacu06-cpdec.log, /tmp/nacu06-cpturns.log (CarPlay); settings: $FEAT/config"
say "undo: sh 06_AA_Proxy_Cluster_Map/uninstall.sh"
if [ "$rc" = 2 ]; then
    say "!! 06 is installed and works, but something in your settings is not used - see the lines with !! above."
    say "!! Put it right in $FEAT/config, run"
    say "!!   sh $FEAT/feature-apply.sh"
    say "!! (it says what is still wrong), then reboot."
fi
nacu_show
[ "$ASK" = 1 ] || exit 0
printf "[NAC UNCHAINED/06] Reboot the NAC now? [y/N] "
read -r a
# over telnet the answer may arrive as "y" + carriage return: anything that starts with y counts
case "$a" in [yY]*) say "rebooting..."; sync
    # a session over SSH has no address of the system bus, and the NAC's reboot needs it
    DBUS_SYSTEM_BUS_ADDRESS=${DBUS_SYSTEM_BUS_ADDRESS:-unix:path=/run/dbus/system_bus_socket} reboot ||
        say "!! the NAC did not take the reboot - switch it off and on" ;;
esac
exit 0
