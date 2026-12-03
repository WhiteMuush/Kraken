#!/usr/bin/env bats
# tests/recon.bats - lib/cmd/recon.sh with fake ping, dig, subfinder, whois.

load helper

setup() {
    kr_setup base session cmd/common cmd/recon
    fake ping; fake whois 0 "Registrar: x"; fake dig 0 "1.2.3.4\n"
    DIR="${KRAKEN_BASE_DIR}/t/recon_example.com"
}

@test "recon: DNS records, subdomains, whois and reverse DNS in the session" {
    fake subfinder
    run cmd_recon --target example.com --session t
    [ "$status" -eq 0 ]
    grep -q '=== A Records ===' "${DIR}/dns_records.txt"
    grep -q '1.2.3.4' "${DIR}/dns_records.txt"
    grep -q "subfinder -d example.com -o ${DIR}/subdomains.txt -silent" "${REC}"
    grep -q 'Registrar' "${DIR}/whois.txt"
    grep -q 'dig +short -x 1.2.3.4' "${REC}"
}

@test "recon: a missing subfinder is a warning, the rest still runs" {
    PATH="${BIN}:/usr/bin:/bin"
    command -v subfinder >/dev/null && skip "subfinder installed"
    run cmd_recon --target example.com --session t
    [ "$status" -eq 0 ]
    [[ "$output" == *"subfinder is missing"* ]]
    [ -s "${DIR}/whois.txt" ]
}

@test "recon: a failing step is reported and fails the run" {
    fake subfinder; fake whois 1
    run cmd_recon --target example.com --session t
    [ "$status" -eq 1 ]
    [[ "$output" == *"whois failed"* ]]
}

@test "recon: without dig nothing runs" {
    rm "${BIN}/dig"
    PATH="${BIN}:/usr/bin:/bin"
    command -v dig >/dev/null && skip "dig installed"
    run cmd_recon --target example.com --session t
    [ "$status" -eq 1 ]
    [[ "$output" == *"dig is missing"* ]]
}
