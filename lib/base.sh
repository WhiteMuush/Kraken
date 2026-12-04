#!/usr/bin/env bash
# lib/base.sh - shared primitives for Kraken: colors, logging (mirrored to the
# session log), prompts, tool checks, validation and the nmap raw-socket fallback.

if [[ -n "${KRAKEN_BASE_LOADED:-}" ]]; then
    return 0
fi
KRAKEN_BASE_LOADED=1

# shellcheck disable=SC2034  # shown by kraken.sh and lib/menu.sh
readonly KRAKEN_VERSION="2.0.0" KRAKEN_NAME="Kraken Pentest Framework"

if [[ -t 2 && -z "${NO_COLOR:-}" ]] && command -v tput >/dev/null 2>&1 \
        && [[ -n "${TERM:-}" && "${TERM}" != dumb ]]; then
    RESET="$(tput sgr0)"; BOLD="$(tput bold)"; DIM="$(tput dim)"
    RED="$(tput setaf 9)"; GREEN="$(tput setaf 10)"; YELLOW="$(tput setaf 11)"
    BLUE="$(tput setaf 12)"; MAGENTA="$(tput setaf 13)"; CYAN="$(tput setaf 14)"
else
    RESET=""; BOLD=""; DIM=""; RED=""; GREEN=""; YELLOW=""; BLUE=""; MAGENTA=""; CYAN=""
fi
# shellcheck disable=SC2034  # BOLD, DIM and CYAN are used by lib/menu.sh
readonly RESET BOLD DIM RED GREEN YELLOW BLUE MAGENTA CYAN

# _log <color> <tag> <msg>: stderr for the operator, plain text for the session log.
_log() {
    local color="$1" tag="$2" msg="$3" stamp
    stamp="$(date '+%Y-%m-%d %H:%M:%S')"
    printf '%s%s%s %s - %s\n' "${color}" "${tag}" "${RESET}" "${stamp}" "${msg}" >&2
    if [[ -n "${KRAKEN_OUTPUT_DIR:-}" && -d "${KRAKEN_OUTPUT_DIR}" ]]; then
        printf '%s %s - %s\n' "${tag}" "${stamp}" "${msg}" >> "${KRAKEN_OUTPUT_DIR}/kraken.log" || true
    fi
}
log_step()    { _log "${MAGENTA}" '[*]' "$*"; }
log_info()    { _log "${BLUE}"    '[i]' "$*"; }
log_success() { _log "${GREEN}"   '[+]' "$*"; }
log_warn()    { _log "${YELLOW}"  '[!]' "$*"; }
log_error()   { _log "${RED}"     '[x]' "$*"; }

# die <msg>: report and stop the whole run.
die() { log_error "$*"; exit 1; }

# ask <label> [default]: one value. read's prompt goes to stderr, so only the
# value reaches a capturing caller on stdout.
ask() {
    local label="$1" default="${2:-}" reply
    if [[ -n "${default}" ]]; then
        read -rp "${label} [${default}]: " reply || true
        printf '%s' "${reply:-$default}"
    else
        read -rp "${label}: " reply || true
        printf '%s' "${reply}"
    fi
}

# need <tool>: 0 if callable, else a message pointing at the install and 1.
need() {
    command -v "$1" >/dev/null 2>&1 && return 0
    log_warn "$1 is missing: install it with ./install.sh, or add it to box.conf"
    return 1
}

# --- Validation: silent predicates, the caller reports -----------------------

valid_ipv4() {
    local o
    [[ "$1" =~ ^([0-9]{1,3})\.([0-9]{1,3})\.([0-9]{1,3})\.([0-9]{1,3})$ ]] || return 1
    for o in "${BASH_REMATCH[@]:1}"; do
        (( 10#$o <= 255 )) || return 1
    done
}

valid_ipv6() { [[ "$1" == *:*:* && "$1" =~ ^([0-9A-Fa-f]{0,4}:){2,7}[0-9A-Fa-f]{0,4}$ ]]; }

# RFC 1123 labels; an all-numeric name must be a real IPv4.
valid_hostname() {
    (( ${#1} <= 253 )) || return 1
    [[ "$1" =~ ^[0-9.]+$ ]] && return 1
    [[ "$1" =~ ^([A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?\.)*[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?$ ]]
}

valid_target() { valid_ipv4 "$1" || valid_ipv6 "$1" || valid_hostname "$1"; }

# http(s) only, a host, no spaces, quotes or shell expansion characters.
valid_url() {
    local re='^https?://[A-Za-z0-9.-]+(:[0-9]{1,5})?(/[A-Za-z0-9._~%/?#&=+:,;@!*-]*)?$'
    [[ "$1" =~ ${re} ]]
}

valid_port() { [[ "$1" =~ ^[0-9]{1,5}$ ]] && (( 10#$1 >= 1 && 10#$1 <= 65535 )); }

# A session is one folder name: no slash, no traversal.
valid_session() { [[ "$1" =~ ^[A-Za-z0-9_-]+$ ]]; }

# --- nmap without raw sockets ---------------------------------------------------

# One probe decides: a rootless box can show CAP_NET_RAW yet fail to open one.
has_raw_socket() {
    case "${_KRAKEN_RAW_SOCKET:-}" in
        yes) return 0 ;;
        no)  return 1 ;;
    esac
    local rc=1
    if command -v python3 >/dev/null 2>&1; then
        python3 -I - <<'PY' 2>/dev/null
import socket, sys
try:
    socket.socket(socket.AF_INET, socket.SOCK_RAW, socket.IPPROTO_TCP).close()
except OSError:
    sys.exit(1)
PY
        rc=$?
    fi
    if (( rc == 0 )); then _KRAKEN_RAW_SOCKET=yes; else _KRAKEN_RAW_SOCKET=no; fi
    return "${rc}"
}

# safe_nmap <args>: nmap, as a TCP connect scan when no raw socket is available.
safe_nmap() {
    local -a priv=()
    if ! has_raw_socket; then
        priv=(--unprivileged)
        if [[ -z "${_KRAKEN_NMAP_NOTICE:-}" ]]; then
            log_warn "No raw socket: nmap runs a TCP connect scan."
            _KRAKEN_NMAP_NOTICE=1
        fi
    fi
    nmap "${priv[@]}" "$@"
}
