#!/usr/bin/env bats
# tests/base.bats - lib/base.sh: validation, logging, the nmap fallback.


bats_require_minimum_version 1.5.0
load helper

setup() { kr_setup base; }

@test "target: hostnames, IPv4 and IPv6" {
    valid_target example.com
    valid_target scanme.nmap.org
    valid_target 10.0.0.1
    valid_target 2001:db8::1
}

@test "target: rejects empty, spaces, shell characters, paths and bad octets" {
    ! valid_target ""
    ! valid_target "a b"
    ! valid_target 'a;id'
    ! valid_target 'a$(id)'
    ! valid_target example.com/admin
    ! valid_target -oX
    ! valid_target 300.1.1.1
}

@test "url: http(s), host, optional port and path; nothing else" {
    valid_url http://example.com
    valid_url https://10.0.0.5:8443/app/
    ! valid_url ftp://x
    ! valid_url "http://x/a b"
    ! valid_url 'http://x/`id`'
    ! valid_url http://
}

@test "port and session name" {
    valid_port 443
    ! valid_port 0
    ! valid_port 70000
    valid_session client_acme-01
    ! valid_session ""
    ! valid_session ../etc
    ! valid_session "a b"
}

@test "logs go to stderr and to the session log, without colors" {
    KRAKEN_OUTPUT_DIR="${BATS_TEST_TMPDIR}/s"
    mkdir -p "${KRAKEN_OUTPUT_DIR}"
    run --separate-stderr log_success "done"
    [ -z "$output" ]
    [[ "$stderr" == *"[+]"*"done"* ]]
    grep -q '^\[+\] .* - done$' "${KRAKEN_OUTPUT_DIR}/kraken.log"
}

@test "need: a missing tool points at the install" {
    PATH="${BIN}" run need subfinder
    [ "$status" -eq 1 ]
    [[ "$output" == *"subfinder is missing"*"install.sh"* ]]
}

@test "safe_nmap: raw socket, plain nmap" {
    fake nmap
    _KRAKEN_RAW_SOCKET=yes run safe_nmap -Pn x
    [ "$(cat "${REC}")" = "nmap -Pn x" ]
}

@test "safe_nmap: no raw socket, a connect scan" {
    fake nmap
    _KRAKEN_RAW_SOCKET=no run safe_nmap -Pn x
    [ "$(cat "${REC}")" = "nmap --unprivileged -Pn x" ]
}

@test "safe_nmap passes nmap's exit code" {
    fake nmap 3
    _KRAKEN_RAW_SOCKET=yes run safe_nmap x
    [ "$status" -eq 3 ]
}
