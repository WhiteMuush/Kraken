#!/usr/bin/env bash
# lib/cmd/vuln.sh - light vulnerability checks: TLS certificate, HTTP methods,
# security headers. Source-only, after lib/cmd/common.sh.

if [[ -n "${KRAKEN_CMD_VULN_LOADED:-}" ]]; then
    return 0
fi
KRAKEN_CMD_VULN_LOADED=1

readonly KR_SECURITY_HEADERS=(x-frame-options content-security-policy strict-transport-security)

# A host without TLS is common: a warning, not a failure.
vuln_cert() {
    local target="$1" port="$2" file="$3" pem
    need openssl || return 0
    pem="$(openssl s_client -connect "${target}:${port}" -servername "${target}" </dev/null 2>/dev/null)" || pem=""
    if [[ -n "${pem}" ]] && openssl x509 -noout -text <<< "${pem}" > "${file}" 2>/dev/null; then
        log_success "TLS certificate saved"
    else
        rm -f -- "${file}"
        log_warn "no TLS certificate on ${target}:${port}"
    fi
}

# vuln_finding <tag> <text> <file>: show and record one finding.
vuln_finding() {
    log_warn "$1: $2"
    printf '%s: %s\n' "$1" "$2" >> "$3"
}

vuln_http() {
    local target="$1" findings="$2" headers allow header server
    allow="$(curl -s -X OPTIONS -I --max-time 10 "http://${target}" | grep -i '^allow:' | tr -d '\r')" || true
    [[ -z "${allow}" ]] || vuln_finding HTTP_METHODS "${allow}" "${findings}"
    headers="$(curl -s -I --max-time 10 "http://${target}")" || { log_warn "no HTTP answer from ${target}"; return 0; }
    for header in "${KR_SECURITY_HEADERS[@]}"; do
        grep -qi "^${header}:" <<< "${headers}" || vuln_finding MISSING_HEADER "${header}" "${findings}"
    done
    server="$(grep -i '^server:' <<< "${headers}" | head -1 | tr -d '\r')" || true
    [[ -z "${server}" ]] || vuln_finding INFO_DISCLOSURE "${server}" "${findings}"
}

cmd_vuln() {
    local dir
    parse_opts "$@"
    require KR_TARGET 'Target (domain or IP)' valid_target
    [[ -n "${KR_PORT}" ]] || KR_PORT=443
    need curl || return 1
    open_session
    dir="${KRAKEN_OUTPUT_DIR}/vuln_${KR_TARGET}"
    mkdir -p -- "${dir}"
    printf '# Vulnerability Assessment - %s\n# Target: %s\n\n' "$(date)" "${KR_TARGET}" > "${dir}/findings.txt"
    log_step "TLS certificate on port ${KR_PORT}..."
    vuln_cert "${KR_TARGET}" "${KR_PORT}" "${dir}/ssl_cert.txt"
    log_step "HTTP methods and security headers..."
    vuln_http "${KR_TARGET}" "${dir}/findings.txt"
    log_success "Vulnerability assessment complete. Results: ${dir}"
    log_info "A basic assessment: use specialized tools for in-depth testing."
}
