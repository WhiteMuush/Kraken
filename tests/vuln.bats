#!/usr/bin/env bats
# tests/vuln.bats - lib/cmd/vuln.sh with fake openssl and curl.

load helper

setup() {
    kr_setup base session cmd/common cmd/vuln
    DIR="${KRAKEN_BASE_DIR}/t/vuln_example.com"
}

@test "vuln: certificate on the given port, missing headers recorded" {
    fake openssl 0 "Certificate:\n"
    fake curl 0 "HTTP/1.1 200 OK\nServer: nginx\nAllow: GET, PUT\n"
    run cmd_vuln --target example.com --port 8443 --session t
    [ "$status" -eq 0 ]
    grep -q 'openssl s_client -connect example.com:8443 -servername example.com' "${REC}"
    grep -q 'MISSING_HEADER: content-security-policy' "${DIR}/findings.txt"
    grep -q 'INFO_DISCLOSURE: Server: nginx' "${DIR}/findings.txt"
    grep -q 'HTTP_METHODS: Allow: GET, PUT' "${DIR}/findings.txt"
}

@test "vuln: port 443 by default; no certificate is a warning" {
    fake openssl 1
    fake curl 0 "HTTP/1.1 200 OK\n"
    run cmd_vuln --target example.com --session t
    [ "$status" -eq 0 ]
    grep -q 'example.com:443' "${REC}"
    [[ "$output" == *"no TLS certificate"* ]]
}
