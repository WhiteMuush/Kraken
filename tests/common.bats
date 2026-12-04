#!/usr/bin/env bats
# tests/common.bats - lib/cmd/common.sh: option parsing and required inputs.

load helper

setup() { kr_setup base session cmd/common; }

@test "parse_opts: fills each option" {
    parse_opts --target example.com --url https://x.io --port 8443 --session acme
    [ "${KR_TARGET}" = example.com ]
    [ "${KR_URL}" = https://x.io ]
    [ "${KR_PORT}" = 8443 ]
    [ "${KR_SESSION}" = acme ]
}

@test "parse_opts: a URL without scheme gets http://" {
    parse_opts --url example.com/app
    [ "${KR_URL}" = http://example.com/app ]
}

@test "parse_opts: bad values, unknown options and missing values exit 2" {
    run parse_opts --target 'x;id'
    [ "$status" -eq 2 ]
    run parse_opts --session ../x
    [ "$status" -eq 2 ]
    run parse_opts --nope
    [ "$status" -eq 2 ]
    run parse_opts --target
    [ "$status" -eq 2 ]
}

@test "require: asks when unset, then validates" {
    KR_TARGET=""
    require KR_TARGET Target valid_target <<< "example.com"
    [ "${KR_TARGET}" = example.com ]
    KR_TARGET=""
    run require KR_TARGET Target valid_target <<< "bad target"
    [ "$status" -eq 1 ]
}

@test "open_session: --session wins, else the default, folder created" {
    KR_SESSION=acme
    open_session
    [ -d "${KRAKEN_BASE_DIR}/acme" ]
    KR_SESSION="" KRAKEN_OUTPUT_DIR="" KRAKEN_SESSION=nightly
    open_session
    [ "${KRAKEN_SESSION_NAME}" = nightly ]
}
