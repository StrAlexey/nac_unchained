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
# ============================================================================

nacu_open_clean() {     # our folder in the RAM goes - only the one this script made
    [ -n "${NACU_OPEN_DIR:-}" ] && [ "$NACU_OPEN_DIR" = "${NACU_TMP:-/tmp}/nacu-src.$$" ] && rm -rf "$NACU_OPEN_DIR"
    NACU_OPEN_DIR=
    return 0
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
    trap nacu_open_clean 0
    trap 'exit 1' HUP INT TERM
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
        0) SRC=$no_dir/s; NACU_OPEN_OF=$1; return 0 ;;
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
