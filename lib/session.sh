#!/usr/bin/env bash
# lib/session.sh - a session is one folder of results under KRAKEN_BASE_DIR.
# Source-only, after lib/base.sh.

if [[ -n "${KRAKEN_SESSION_LOADED:-}" ]]; then
    return 0
fi
KRAKEN_SESSION_LOADED=1

# In a RedZone box only REDZONE_DATA survives the run.
KRAKEN_BASE_DIR="${KRAKEN_BASE_DIR:-${REDZONE_DATA:+${REDZONE_DATA}/}kraken_output}"
KRAKEN_SESSION_NAME=""
KRAKEN_OUTPUT_DIR=""

# session_use <name>: create the session folder and make it current.
# shellcheck disable=SC2034  # KRAKEN_SESSION_NAME is read by lib/menu.sh and report.sh
session_use() {
    valid_session "$1" || die "invalid session name: $1 (letters, digits, _ and - only)"
    KRAKEN_SESSION_NAME="$1"
    KRAKEN_OUTPUT_DIR="${KRAKEN_BASE_DIR}/$1"
    mkdir -p -- "${KRAKEN_OUTPUT_DIR}" || die "cannot create ${KRAKEN_OUTPUT_DIR}"
}

# session_default: KRAKEN_SESSION, else one session per day.
session_default() { printf '%s' "${KRAKEN_SESSION:-session_$(date +%Y%m%d)}"; }

# session_names: existing sessions, newest name first.
session_names() {
    local dir
    for dir in "${KRAKEN_BASE_DIR}"/*/; do
        [[ -d "${dir}" ]] || continue
        dir="${dir%/}"
        printf '%s\n' "${dir##*/}"
    done | sort -r
}

# session_list: one line per session: name, size, file count.
session_list() {
    local -a names
    local name dir
    mapfile -t names < <(session_names)
    if (( ${#names[@]} == 0 )); then
        printf 'No sessions in %s\n' "${KRAKEN_BASE_DIR}"
        return 0
    fi
    for name in "${names[@]}"; do
        dir="${KRAKEN_BASE_DIR}/${name}"
        printf '%-32s %6s  %s files\n' "${name}" "$(du -sh -- "${dir}" | cut -f1)" \
            "$(find "${dir}" -type f | wc -l)"
    done
}
