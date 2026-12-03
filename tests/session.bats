#!/usr/bin/env bats
# tests/session.bats - lib/session.sh: where a session lives and how it is named.

load helper

setup() { kr_setup base session; }

@test "root: KRAKEN_BASE_DIR, else REDZONE_DATA/kraken_output, else ./kraken_output" {
    run env -u KRAKEN_BASE_DIR REDZONE_DATA=/data bash -c 'source "${KRAKEN_ROOT}/lib/base.sh"; source "${KRAKEN_ROOT}/lib/session.sh"; printf %s "${KRAKEN_BASE_DIR}"'
    [ "$output" = /data/kraken_output ]
    run env -u KRAKEN_BASE_DIR -u REDZONE_DATA bash -c 'source "${KRAKEN_ROOT}/lib/base.sh"; source "${KRAKEN_ROOT}/lib/session.sh"; printf %s "${KRAKEN_BASE_DIR}"'
    [ "$output" = kraken_output ]
}

@test "session_use: creates the folder and sets the globals" {
    session_use acme
    [ "${KRAKEN_SESSION_NAME}" = acme ]
    [ "${KRAKEN_OUTPUT_DIR}" = "${KRAKEN_BASE_DIR}/acme" ]
    [ -d "${KRAKEN_OUTPUT_DIR}" ]
}

@test "session_use: refuses a bad name" {
    run session_use ../x
    [ "$status" -eq 1 ]
    [[ "$output" == *"invalid session name"* ]]
}

@test "session_default: KRAKEN_SESSION, else one session per day" {
    KRAKEN_SESSION=nightly run session_default
    [ "$output" = nightly ]
    KRAKEN_SESSION="" run session_default
    [[ "$output" =~ ^session_[0-9]{8}$ ]]
}

@test "session_list: newest name first, with file counts" {
    mkdir -p "${KRAKEN_BASE_DIR}/a" "${KRAKEN_BASE_DIR}/b"
    : > "${KRAKEN_BASE_DIR}/b/x.txt"
    run session_list
    [ "$status" -eq 0 ]
    [[ "${lines[0]}" == "b"*"1 files"* ]]
    [[ "${lines[1]}" == "a"*"0 files"* ]]
}

@test "session_list: nothing yet is not an error" {
    run session_list
    [ "$status" -eq 0 ]
    [[ "$output" == *"No sessions"* ]]
}
