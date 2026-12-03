#!/usr/bin/env bats
# tests/report.bats - lib/cmd/report.sh on a fixture session.

load helper

setup() {
    kr_setup base session cmd/common cmd/report
    S="${KRAKEN_BASE_DIR}/acme"
    mkdir -p "${S}/recon_example.com" "${S}/scan_10.0.0.5" "${S}/vuln_example.com"
    printf 'a.example.com\nb.example.com\n' > "${S}/recon_example.com/subdomains.txt"
    printf '22/tcp open ssh\n80/tcp open http\n' > "${S}/scan_10.0.0.5/nmap_services.txt"
    printf 'MISSING_HEADER: x-frame-options\n' > "${S}/vuln_example.com/findings.txt"
}

@test "report: text and Markdown, with the right counts" {
    run cmd_report --session acme
    [ "$status" -eq 0 ]
    txt="$(ls "${S}"/REPORT_*.txt)"
    md="$(ls "${S}"/REPORT_*.md)"
    grep -q 'Total Findings    : 1$' "${txt}"
    grep -q 'Hosts Scanned     : 2$' "${txt}"
    grep -q 'Open Ports Found  : 2$' "${txt}"
    grep -q 'Subdomains found: 2' "${txt}"
    grep -q '| Open ports found | 2 |' "${md}"
}

@test "report: an empty session counts zeros, once" {
    mkdir -p "${KRAKEN_BASE_DIR}/empty"
    run cmd_report --session empty
    [ "$status" -eq 0 ]
    grep -q 'Total Findings    : 0$' "${KRAKEN_BASE_DIR}"/empty/REPORT_*.txt
    grep -q 'No port scan data found.' "${KRAKEN_BASE_DIR}"/empty/REPORT_*.txt
}

@test "report: an unknown session is an error" {
    run cmd_report --session nope
    [ "$status" -eq 1 ]
    [[ "$output" == *"no session named nope"* ]]
}
