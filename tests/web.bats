#!/usr/bin/env bats
# tests/web.bats - lib/cmd/web.sh with a fake curl.

load helper

setup() {
    kr_setup base session cmd/common cmd/web
    DIR="${KRAKEN_BASE_DIR}/t/web_example.com"
}

@test "web: headers, paths, technologies and robots.txt" {
    fake curl 0 "200"
    run cmd_web --url http://example.com --session t
    [ "$status" -eq 0 ]
    [ -f "${DIR}/headers.txt" ]
    grep -q 'FOUND: /admin (HTTP 200)' "${DIR}/directories.txt"
    [ -f "${DIR}/technologies.txt" ]
    [ -f "${DIR}/robots.txt" ]
    grep -q -- '--max-time' "${REC}"
}

@test "web: an unreachable server stops the run" {
    fake curl 7
    run cmd_web --url http://example.com --session t
    [ "$status" -eq 1 ]
    [[ "$output" == *"cannot reach http://example.com"* ]]
    [ ! -f "${DIR}/directories.txt" ]
}

@test "web: the folder name keeps the port and path readable" {
    fake curl 0 "200"
    cmd_web --url https://example.com:8443/app --session t
    [ -d "${KRAKEN_BASE_DIR}/t/web_example.com_8443_app" ]
}
