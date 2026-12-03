#!/usr/bin/env bats
# tests/entry.bats - kraken.sh: the command form and the menu.

load helper

setup() {
    kr_setup
    export _KRAKEN_RAW_SOCKET=yes
    KR="${KRAKEN_ROOT}/kraken.sh"
}

@test "--help lists every module and the sessions command" {
    run "${KR}" --help
    [ "$status" -eq 0 ]
    for m in recon scan web vuln report sessions; do
        [[ "$output" == *"${m}"* ]]
    done
}

@test "--version" {
    run "${KR}" --version
    [ "$output" = "Kraken Pentest Framework v2.0.0" ]
}

@test "an unknown command is a usage error" {
    run "${KR}" nope
    [ "$status" -eq 2 ]
    [[ "$output" == *"unknown command: nope"* ]]
}

@test "a module runs end to end in the named session" {
    fake nmap
    run "${KR}" scan --target 10.0.0.5 --session acme
    [ "$status" -eq 0 ]
    [ -d "${KRAKEN_BASE_DIR}/acme/scan_10.0.0.5" ]
    fake nmap 4
    run "${KR}" scan --target 10.0.0.5 --session acme
    [ "$status" -eq 4 ]
}

@test "sessions lists them" {
    mkdir -p "${KRAKEN_BASE_DIR}/acme"
    run "${KR}" sessions
    [ "$status" -eq 0 ]
    [[ "$output" == *acme* ]]
}

@test "menu: pick a session, run a module, quit" {
    fake nmap
    run bash -c "printf 'acme\n2\n10.0.0.5\n\nq\n' | '${KR}'"
    [ "$status" -eq 0 ]
    [ -d "${KRAKEN_BASE_DIR}/acme/scan_10.0.0.5" ]
}

@test "menu: a bad input or a failing module returns to the menu" {
    fake nmap 1
    run bash -c "printf '\n2\nbad target!\n\n2\n10.0.0.5\n\nx\n\nq\n' | '${KR}'"
    [ "$status" -eq 0 ]
    [[ "$output" == *"invalid target"* ]]
    [[ "$output" == *"nmap failed"* ]]
    [[ "$output" == *"Invalid option"* ]]
}
