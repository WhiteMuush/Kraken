#!/usr/bin/env bash
# lib/cmd/scan.sh - port scanning: a quick top-100 scan, then services on the
# open ports. Source-only, after lib/cmd/common.sh.

if [[ -n "${KRAKEN_CMD_SCAN_LOADED:-}" ]]; then
    return 0
fi
KRAKEN_CMD_SCAN_LOADED=1

cmd_scan() {
    local dir rc=0
    parse_opts "$@"
    require KR_TARGET 'Target (IP or domain)' valid_target
    need nmap || return 1
    open_session
    dir="${KRAKEN_OUTPUT_DIR}/scan_${KR_TARGET}"
    mkdir -p -- "${dir}"
    log_step "Quick scan (top 100 ports)..."
    safe_nmap -Pn -T4 --top-ports 100 -oN "${dir}/nmap_quick.txt" "${KR_TARGET}" >/dev/null || rc=$?
    if (( rc == 0 )); then
        log_step "Service and version detection..."
        safe_nmap -Pn -sV --open -oN "${dir}/nmap_services.txt" "${KR_TARGET}" || rc=$?
    fi
    if (( rc )); then
        log_error "nmap failed (exit ${rc})"
        return "${rc}"
    fi
    log_success "Port scanning complete. Results: ${dir}"
}
