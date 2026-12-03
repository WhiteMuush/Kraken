#!/usr/bin/env bash
# lib/cmd/report.sh - one session's results as a text and a Markdown report.
# Source-only, after lib/cmd/common.sh.

if [[ -n "${KRAKEN_CMD_REPORT_LOADED:-}" ]]; then
    return 0
fi
KRAKEN_CMD_REPORT_LOADED=1

readonly KR_FINDING_RE='^(MISSING_HEADER|HTTP_METHODS|INFO_DISCLOSURE):'
readonly KR_OPEN_PORT_RE='^[0-9]+/(tcp|udp)[[:space:]]+open'

# count_matches <regex> <file...>: matching lines across files, 0 when none.
count_matches() {
    local re="$1"; shift
    cat -- "$@" 2>/dev/null | grep -cE "${re}" || true
}

# report_counts: fill R_FINDINGS R_HOSTS R_PORTS R_TARGETS for the session.
# Called directly, never captured, so the globals survive.
report_counts() {
    local d
    local -a names=()
    R_FINDINGS="$(count_matches "${KR_FINDING_RE}" "${KRAKEN_OUTPUT_DIR}"/vuln_*/findings.txt)"
    R_PORTS="$(count_matches "${KR_OPEN_PORT_RE}" "${KRAKEN_OUTPUT_DIR}"/scan_*/nmap_services.txt)"
    R_HOSTS=0
    for d in "${KRAKEN_OUTPUT_DIR}"/recon_*/ "${KRAKEN_OUTPUT_DIR}"/scan_*/; do
        [[ -d "${d}" ]] && R_HOSTS=$((R_HOSTS + 1))
    done
    for d in "${KRAKEN_OUTPUT_DIR}"/*_*/; do
        [[ -d "${d}" ]] || continue
        d="${d%/}"; d="${d##*/}"
        names+=("${d#*_}")
    done
    R_TARGETS=""
    if (( ${#names[@]} )); then
        R_TARGETS="$(printf '%s\n' "${names[@]}" | sort -u | paste -sd, -)"
    fi
}

# section_dirs <prefix>: the session folders of one module.
section_dirs() {
    local d
    for d in "${KRAKEN_OUTPUT_DIR}/$1"*/; do
        if [[ -d "${d}" ]]; then
            printf '%s\n' "${d%/}"
        fi
    done
}

banner() { printf '==========================================\n    %s\n==========================================\n\n' "$1"; }

report_recon() {
    local dir
    banner "RECONNAISSANCE RESULTS"
    [[ -n "$(section_dirs recon_)" ]] || { printf 'No reconnaissance data found.\n\n'; return 0; }
    while IFS= read -r dir; do
        printf 'Target: %s\n----------------------------------------\n' "${dir##*/recon_}"
        if [[ -f "${dir}/subdomains.txt" ]]; then
            printf '  Subdomains found: %s\n' "$(wc -l < "${dir}/subdomains.txt")"
            head -10 "${dir}/subdomains.txt" | sed 's/^/    - /'
        fi
        if [[ -f "${dir}/dns_records.txt" ]]; then
            printf '  DNS Records:\n'
            grep -A2 '===' "${dir}/dns_records.txt" | sed 's/^/    /' || true
        fi
        printf '\n'
    done < <(section_dirs recon_)
}

report_scan() {
    local dir f
    banner "PORT SCANNING RESULTS"
    [[ -n "$(section_dirs scan_)" ]] || { printf 'No port scan data found.\n\n'; return 0; }
    while IFS= read -r dir; do
        f="${dir}/nmap_services.txt"
        printf 'Target: %s\n----------------------------------------\n' "${dir##*/scan_}"
        if [[ -f "${f}" ]]; then
            printf '  Open ports: %s\n\n  Services detected:\n' "$(count_matches "${KR_OPEN_PORT_RE}" "${f}")"
            grep -E "${KR_OPEN_PORT_RE}" "${f}" | sed 's/^/    /' || true
        else
            printf '  No scan data available\n'
        fi
        printf '\n'
    done < <(section_dirs scan_)
}

report_web() {
    local dir
    banner "WEB ENUMERATION RESULTS"
    [[ -n "$(section_dirs web_)" ]] || { printf 'No web enumeration data found.\n\n'; return 0; }
    while IFS= read -r dir; do
        printf 'Target: %s\n----------------------------------------\n' "${dir##*/web_}"
        if [[ -f "${dir}/headers.txt" ]]; then
            printf '  HTTP Status: %s\n' "$(head -1 "${dir}/headers.txt" | tr -d '\r')"
        fi
        if [[ -f "${dir}/directories.txt" ]]; then
            printf '  Directories found: %s\n' "$(count_matches '^FOUND:' "${dir}/directories.txt")"
            grep -E '^(FOUND|FORBIDDEN|AUTH):' "${dir}/directories.txt" | sed 's/^/    /' || true
        fi
        if [[ -f "${dir}/technologies.txt" ]]; then
            printf '  Technologies:\n'
            grep -vE '^#|^$' "${dir}/technologies.txt" | sed 's/^/    /' || true
        fi
        printf '\n'
    done < <(section_dirs web_)
}

report_vuln() {
    local dir
    banner "VULNERABILITY ASSESSMENT"
    [[ -n "$(section_dirs vuln_)" ]] || { printf 'No vulnerability data found.\n\n'; return 0; }
    while IFS= read -r dir; do
        printf 'Target: %s\n----------------------------------------\n' "${dir##*/vuln_}"
        if [[ -f "${dir}/findings.txt" ]]; then
            grep -v '^#' "${dir}/findings.txt" | sed 's/^/  /' || true
        else
            printf '  No findings recorded\n'
        fi
        printf '\n'
    done < <(section_dirs vuln_)
}

# report_recommendations: the fixed advice, numbered.
report_recommendations() {
    local i=0 line
    for line in "Review and patch all identified vulnerabilities, critical and high first." \
        "Add the missing security headers (X-Frame-Options, Content-Security-Policy, Strict-Transport-Security)." \
        "Close unused ports and disable unnecessary services." \
        "Run periodic penetration tests and continuous monitoring." \
        "Keep systems and dependencies patched."; do
        i=$((i + 1))
        printf '%s. %s\n' "${i}" "${line}"
    done
}

report_text() {
    banner "KRAKEN PENTEST REPORT"
    printf 'Generated: %s\nOperator: %s@%s\nSession: %s\n\n' \
        "$(date '+%Y-%m-%d %H:%M:%S')" "$(whoami)" "$(hostname)" "${KRAKEN_SESSION_NAME}"
    banner "EXECUTIVE SUMMARY"
    printf 'Total Findings    : %s\nHosts Scanned     : %s\nOpen Ports Found  : %s\n\n' \
        "${R_FINDINGS}" "${R_HOSTS}" "${R_PORTS}"
    banner "SCOPE"
    printf 'Target(s): %s\nOutput Directory: %s\n\n' "${R_TARGETS:-None}" "${KRAKEN_OUTPUT_DIR}"
    report_recon
    report_scan
    report_web
    report_vuln
    banner "RECOMMENDATIONS"
    report_recommendations
    printf '\nReport generated by: %s v%s\nFor authorized security testing only\n' "${KRAKEN_NAME}" "${KRAKEN_VERSION}"
}

# md_section <title> <prefix>: each folder's text files, fenced.
md_section() {
    local dir f
    printf '## %s\n\n' "$1"
    [[ -n "$(section_dirs "$2")" ]] || { printf '_No data found._\n\n'; return 0; }
    while IFS= read -r dir; do
        printf '### %s\n\n' "${dir##*/"$2"}"
        for f in "${dir}"/*.txt; do
            [[ -f "${f}" ]] || continue
            printf '**%s**\n```\n' "${f##*/}"
            grep -vE '^#|^$' "${f}" | head -40 || true
            printf '```\n\n'
        done
    done < <(section_dirs "$2")
}

report_markdown() {
    printf '# Kraken Pentest Report\n\n- **Generated:** %s\n- **Operator:** %s@%s\n- **Session:** %s\n\n' \
        "$(date '+%Y-%m-%d %H:%M:%S')" "$(whoami)" "$(hostname)" "${KRAKEN_SESSION_NAME}"
    printf '## Executive summary\n\n| Metric | Value |\n|--------|-------|\n'
    printf '| Total findings | %s |\n| Hosts scanned | %s |\n| Open ports found | %s |\n\n' \
        "${R_FINDINGS}" "${R_HOSTS}" "${R_PORTS}"
    printf '**Scope:** %s\n\n' "${R_TARGETS:-None}"
    md_section "Reconnaissance" recon_
    md_section "Port scanning" scan_
    md_section "Web enumeration" web_
    md_section "Vulnerability assessment" vuln_
    printf '## Recommendations\n\n'
    report_recommendations
    printf '\n---\n_Report generated by %s v%s. For authorized security testing only._\n' "${KRAKEN_NAME}" "${KRAKEN_VERSION}"
}

cmd_report() {
    local name stamp
    parse_opts "$@"
    name="${KR_SESSION:-${KRAKEN_SESSION_NAME:-$(session_default)}}"
    [[ -d "${KRAKEN_BASE_DIR}/${name}" ]] || die "no session named ${name} in ${KRAKEN_BASE_DIR}"
    session_use "${name}"
    report_counts
    stamp="$(date +%Y%m%d_%H%M%S)"
    report_text > "${KRAKEN_OUTPUT_DIR}/REPORT_${stamp}.txt"
    report_markdown > "${KRAKEN_OUTPUT_DIR}/REPORT_${stamp}.md"
    log_success "Reports: ${KRAKEN_OUTPUT_DIR}/REPORT_${stamp}.{txt,md}"
}
