#!/usr/bin/env bash
# lib/cmd/common.sh - option parsing and required inputs, shared by every
# module command. Source-only, after lib/base.sh and lib/session.sh.

if [[ -n "${KRAKEN_CMD_COMMON_LOADED:-}" ]]; then
    return 0
fi
KRAKEN_CMD_COMMON_LOADED=1

# The modules in menu order: "<command>|<label>". Each has cmd_<command>.
# shellcheck disable=SC2034  # read by kraken.sh and lib/menu.sh
readonly KR_MODULES=(
    "recon|Reconnaissance" "scan|Port scanning" "web|Web enumeration"
    "vuln|Vulnerability assessment" "report|Generate report"
)

KR_TARGET="" KR_URL="" KR_PORT="" KR_SESSION=""

# usage_err <msg>: a wrong invocation. Code 2 tells a caller it was misused.
usage_err() { log_error "$*"; exit 2; }

# parse_opts [--opt value]...: fill KR_*. Each value is validated here.
# shellcheck disable=SC2034  # KR_* are read by lib/cmd/*.sh
parse_opts() {
    KR_TARGET="" KR_URL="" KR_PORT="" KR_SESSION=""
    while (( $# )); do
        (( $# >= 2 )) || usage_err "$1 needs a value"
        case "$1" in
            --target)  KR_TARGET="$2"; valid_target "$2" || usage_err "invalid target: $2" ;;
            --url)     KR_URL="$(with_scheme "$2")"
                       valid_url "${KR_URL}" || usage_err "invalid url: $2" ;;
            --port)    KR_PORT="$2"; valid_port "$2" || usage_err "invalid port: $2" ;;
            --session) KR_SESSION="$2"; valid_session "$2" || usage_err "invalid session: $2" ;;
            *) usage_err "unknown option: $1" ;;
        esac
        shift 2
    done
}

# with_scheme <url>: add http:// when no scheme is given.
with_scheme() {
    if [[ "$1" =~ ^[A-Za-z]+:// ]]; then printf '%s' "$1"; else printf 'http://%s' "$1"; fi
}

# require <VAR> <label> <validator> [default]: ask when unset, then validate.
require() {
    local var="$1" label="$2" check="$3" default="${4:-}"
    if [[ -z "${!var}" ]]; then
        printf -v "${var}" '%s' "$(ask "${label}" "${default}")"
    fi
    "${check}" "${!var}" || die "invalid ${label,,}: ${!var}"
}

# open_session: --session, else the current one (menu), else the default.
open_session() {
    if [[ -n "${KR_SESSION}" ]]; then
        session_use "${KR_SESSION}"
    elif [[ -z "${KRAKEN_OUTPUT_DIR}" ]]; then
        session_use "$(session_default)"
    fi
}

# finish <label> <dir>: closing line; 1 when a step failed (_KR_FAILED).
finish() {
    if (( ${_KR_FAILED:-0} )); then
        log_error "$1 finished with ${_KR_FAILED} failed step(s). Results: $2"
        return 1
    fi
    log_success "$1 complete. Results: $2"
}
