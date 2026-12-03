#!/usr/bin/env bash
# lib/cmd/recon.sh - reconnaissance: reachability, DNS records, subdomains,
# WHOIS and reverse DNS. Source-only, after lib/cmd/common.sh.

if [[ -n "${KRAKEN_CMD_RECON_LOADED:-}" ]]; then
    return 0
fi
KRAKEN_CMD_RECON_LOADED=1

# ICMP is often filtered: a silent host is a warning, never a failure.
recon_ping() {
    need ping || return 0
    if ping -c 1 -W 2 "$1" >/dev/null 2>&1; then
        log_success "Target is reachable"
    else
        log_warn "Target may be down or blocking ICMP"
    fi
}

recon_dns() {
    local target="$1" file="$2" rtype answer
    {
        printf '# DNS Records for %s - %s\n\n' "${target}" "$(date)"
        for rtype in A AAAA MX NS TXT CNAME; do
            printf '=== %s Records ===\n' "${rtype}"
            answer="$(dig +short "${rtype}" "${target}")" || return 1
            printf '%s\n\n' "${answer:-No ${rtype} records found}"
        done
    } > "${file}"
}

# A missing subfinder is a warning: it is optional on a native install.
recon_subdomains() {
    local target="$1" file="$2" count=0
    need subfinder || return 0
    log_step "Searching subdomains with subfinder..."
    subfinder -d "${target}" -o "${file}" -silent || return 1
    [[ ! -f "${file}" ]] || count="$(wc -l < "${file}")"
    log_success "Found ${count} subdomains"
}

recon_whois() { whois "$1" > "$2"; }

recon_reverse() {
    local target="$1" file="$2" ip
    ip="$(dig +short A "${target}" | head -1)"
    [[ -n "${ip}" ]] || { log_warn "No A record: reverse DNS skipped"; return 0; }
    dig +short -x "${ip}" > "${file}"
}

# step <label> <fn> [args]: run one step; a failure is logged and counted.
step() {
    local label="$1"; shift
    log_step "${label}..."
    if "$@"; then
        return 0
    fi
    log_error "${label} failed"
    _KR_FAILED=$((_KR_FAILED + 1))
}

cmd_recon() {
    parse_opts "$@"
    require KR_TARGET 'Target (domain or IP)' valid_target
    need dig || return 1
    open_session
    local dir="${KRAKEN_OUTPUT_DIR}/recon_${KR_TARGET}"
    mkdir -p -- "${dir}"
    _KR_FAILED=0
    recon_ping "${KR_TARGET}"
    step "DNS records" recon_dns "${KR_TARGET}" "${dir}/dns_records.txt"
    step "Subdomains" recon_subdomains "${KR_TARGET}" "${dir}/subdomains.txt"
    if need whois; then
        step "whois" recon_whois "${KR_TARGET}" "${dir}/whois.txt"
    fi
    step "Reverse DNS" recon_reverse "${KR_TARGET}" "${dir}/reverse_dns.txt"
    finish "Reconnaissance" "${dir}"
}
