# ============================================================================
# NAC UNCHAINED - the packed files of a feature folder, opened for its scripts
# (version 1, 26.12.2026). Not a program: install.sh, uninstall.sh and
# check-clean.sh of a feature read it in (". _framework/open.sh"). It is not
# copied to the NAC's /opt.
#
#   nacu_open DIR    DIR = a feature folder. Its bin/ and payload/ are packed
#                    into DIR/pack.bin; a file an owner may change or replace
#                    lies next to it as it is. _framework/nacu-open puts all of
#                    them into a new folder in the RAM (/tmp/nacu-src.NUMBER)
#                    and SRC is set to it: $SRC/bin and $SRC/payload are what
#                    DIR/bin and DIR/payload were. The folder goes when the
#                    script ends.
#                    0 = SRC is set (to DIR itself when DIR has no pack.bin)
#                    1 = not opened: NACU_OPEN_WHY says why, SRC is as it was
#
# Nothing of the NAC is changed and nothing stays on it. A pack opens only on
# a firmware this package is made for.
# NACU_ROOT, NACU_TMP, and NACU_OPEN (a program to run in the place of
# _framework/nacu-open), are only for tests on a PC (empty on the NAC).
# Plain BusyBox 1.21.1 ash (no "command"). But for SRC every name here starts
# with nacu_open, NACU_OPEN or no_, so the script's own names are never touched.
#
# This fork (27.12.2026): pack.bin is that of release 2.0, as it is. What the
# fork changed or added lies next to it in pack-fork.bin: a tar archive, packed
# with gzip and encrypted with the NAC's own openssl. It is laid over the opened
# files. Its key is the checksum of what pack.bin gave (feature-apply.sh), so it
# opens where pack.bin does, and only with the pack.bin it was made for. The
# list MD5 in it is checked before anything of it is used.
# ============================================================================

nacu_open_clean() {     # our folder in the RAM goes - only the one this script made
    [ -n "${NACU_OPEN_DIR:-}" ] && [ "$NACU_OPEN_DIR" = "${NACU_TMP:-/tmp}/nacu-src.$$" ] && rm -rf "$NACU_OPEN_DIR"
    NACU_OPEN_DIR=
    return 0
}

nacu_open_fork() {      # DIR: what this fork changed, laid over the opened files. 1 = not possible
    [ -f "$1/pack-fork.bin" ] || return 0
    NACU_OPEN_KEY=$(md5sum < "$no_dir/s/payload/feature-apply.sh") && NACU_OPEN_KEY=${NACU_OPEN_KEY%% *}
    export NACU_OPEN_KEY
    mkdir "$no_dir/f" && ${NACU_OPEN_SSL:-openssl} enc -d -aes-256-cbc -md sha256 -pass env:NACU_OPEN_KEY -in "$1/pack-fork.bin" -out "$no_dir/f.tgz" 2>/dev/null &&
        tar -xzf "$no_dir/f.tgz" -C "$no_dir/f" 2>/dev/null && [ -s "$no_dir/f/MD5" ] &&
        (cd "$no_dir/f" && md5sum -c MD5 > /dev/null 2>&1)
    no_rc=$?
    unset NACU_OPEN_KEY
    [ "$no_rc" = 0 ] || return 1
    rm -f "$no_dir/f.tgz" "$no_dir/f/MD5"
    mkdir -p "$no_dir/s/bin" "$no_dir/s/payload" && cp -R "$no_dir/f/." "$no_dir/s/" || return 1
    rm -rf "$no_dir/f"
}

nacu_open() {
    NACU_OPEN_WHY=
    [ -f "$1/pack.bin" ] || { SRC=$1; return 0; }
    if [ -n "${NACU_OPEN_DIR:-}" ] && [ "${NACU_OPEN_OF:-}" = "$1" ]; then return 0; fi       # opened already
    no_dir=${NACU_TMP:-/tmp}/nacu-src.$$
    rm -rf "$no_dir"
    if ! mkdir "$no_dir" || ! chmod 700 "$no_dir" || ! mkdir "$no_dir/s"; then
        rm -rf "$no_dir"
        NACU_OPEN_WHY="cannot make the folder $no_dir (no room in the RAM?)"
        return 1
    fi
    NACU_OPEN_DIR=$no_dir
    if [ "${NACU_HOLD_ON:-}" = 1 ]; then         # hold.sh is at work: a dropped link does not stop us, and nacu_end shows what was said
        trap nacu_end 0
        trap 'exit 130' INT
        trap 'exit 143' TERM
    else
        trap nacu_open_clean 0
        trap 'exit 1' HUP INT TERM
    fi
    no_run=${NACU_OPEN:-}
    if [ -z "$no_run" ]; then
        # the program is run from a copy in the RAM: the package may lie where nothing can be run (a USB stick), and a
        # copy over FTP loses the right to run
        no_run=$no_dir/nacu-open
        if ! cp "$1/../_framework/nacu-open" "$no_run" || ! chmod 755 "$no_run"; then
            nacu_open_clean
            NACU_OPEN_WHY="_framework/nacu-open not found - copy the whole NAC_UNCHAINED folder"
            return 1
        fi
    fi
    "$no_run" "$1/pack.bin" "$1" "$no_dir/s"
    no_rc=$?
    if [ "$no_rc" = 126 ] && [ -z "${NACU_OPEN:-}" ]; then      # the RAM folder lets no program run: then from where it lies
        chmod 755 "$1/../_framework/nacu-open" 2>/dev/null
        "$1/../_framework/nacu-open" "$1/pack.bin" "$1" "$no_dir/s"
        no_rc=$?
    fi
    case "$no_rc" in
        0) if nacu_open_fork "$1"; then SRC=$no_dir/s; NACU_OPEN_OF=$1; return 0; fi
           NACU_OPEN_WHY="pack-fork.bin of this folder is not as built or does not belong to its pack.bin, or there is no room in the RAM - copy the whole NAC_UNCHAINED folder again (FTP: binary mode)" ;;
        2) NACU_OPEN_WHY="pack.bin of this folder cannot be read - copy the whole NAC_UNCHAINED folder again" ;;
        3) no_fw=$(sed -n 's/^VERSION_ID=//p' "${NACU_ROOT:-}/etc/os-release" 2>/dev/null | head -n 1 | sed 's/"//g; s/[^!-~]//g')
           NACU_OPEN_WHY="the files of this folder are packed and open only on a firmware this package is made for - the stock files of this NAC are not those of one (it names its firmware: ${no_fw:-no VERSION_ID in /etc/os-release})" ;;
        4) NACU_OPEN_WHY="pack.bin of this folder is not as built, or a file that belongs next to it is missing - copy the folder again (FTP: binary mode)" ;;
        5) NACU_OPEN_WHY="cannot write to $no_dir (no room in the RAM?)" ;;
        6) NACU_OPEN_WHY="not enough free memory to open pack.bin of this folder" ;;
        *) NACU_OPEN_WHY="_framework/nacu-open could not run on this NAC (code $no_rc)" ;;
    esac
    nacu_open_clean
    return 1
}
