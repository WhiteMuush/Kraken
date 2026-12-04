#!/usr/bin/env bats
# tests/scan.bats - lib/cmd/scan.sh with a fake nmap.

load helper

setup() {
    kr_setup base session cmd/common cmd/scan
    export _KRAKEN_RAW_SOCKET=yes
    DIR="${KRAKEN_BASE_DIR}/t/scan_10.0.0.5"
}

@test "scan: a quick scan then a service scan, both kept" {
    fake nmap 0 "22/tcp open ssh\n"
    run cmd_scan --target 10.0.0.5 --session t
    [ "$status" -eq 0 ]
    [ "$(sed -n 1p "${REC}")" = "nmap -Pn -T4 --top-ports 100 -oN ${DIR}/nmap_quick.txt 10.0.0.5" ]
    [ "$(sed -n 2p "${REC}")" = "nmap -Pn -sV --open -oN ${DIR}/nmap_services.txt 10.0.0.5" ]
}

@test "scan: an nmap failure is reported with its code" {
    fake nmap 1
    run cmd_scan --target 10.0.0.5 --session t
    [ "$status" -eq 1 ]
    [[ "$output" == *"nmap failed (exit 1)"* ]]
}

@test "scan: no nmap, no scan" {
    PATH="${BIN}:/usr/bin:/bin"
    command -v nmap >/dev/null && skip "nmap installed"
    run cmd_scan --target 10.0.0.5 --session t
    [ "$status" -eq 1 ]
    [[ "$output" == *"nmap is missing"* ]]
}
