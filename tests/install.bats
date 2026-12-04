#!/usr/bin/env bats
# tests/install.bats - install.sh reads box.conf; --dry-run touches nothing.

load helper

setup() {
    kr_setup
    INSTALL="${KRAKEN_ROOT}/install.sh"
    # shellcheck source=../install.sh
    source "${INSTALL}"
    CONF="${BATS_TEST_TMPDIR}/box.conf"
}

@test "box_value: reads a key, ignores comments" {
    printf '# packages=no\npackages=nmap whois # inline\nbinaries=subfinder\n' > "${CONF}"
    [ "$(box_value "${CONF}" packages)" = "nmap whois " ]
    [ "$(box_value "${CONF}" binaries)" = subfinder ]
}

@test "the real box.conf: Debian packages and subfinder" {
    [[ "$(box_value "${KRAKEN_ROOT}/box.conf" packages)" == *"nmap"*"iputils-ping"* ]]
    [ "$(box_value "${KRAKEN_ROOT}/box.conf" binaries)" = subfinder ]
}

@test "subfinder is pinned per arch, same archives and checksums as RedZone" {
    run binary_spec subfinder amd64
    [ "$output" = "https://github.com/projectdiscovery/subfinder/releases/download/v2.17.0/subfinder_2.17.0_linux_amd64.zip a39c3e5c7a26ef3c430915c4d6cbf7716a00f26769a75e9405aba796142eba37 subfinder" ]
    run binary_spec subfinder arm64
    [[ "$output" == *"_arm64.zip 24913d49dddc1d3a5e99a4a7580da5be980959b9415b96f52c4f7f4124392190 subfinder" ]]
    run binary_spec subfinder riscv64
    [ "$status" -eq 1 ]
}

@test "--dry-run: apt with curl and python3 for the zip, the pinned subfinder" {
    fake apt-get
    _KRAKEN_ARCH=amd64 run "${INSTALL}" --dry-run
    [ "$status" -eq 0 ]
    [[ "$output" == *"apt-get install -y --no-install-recommends nmap"*"ca-certificates python3"* ]]
    [[ "$output" == *"subfinder_2.17.0_linux_amd64.zip"* ]]
    [ ! -e "${REC}" ]
}

@test "without apt-get it stops and lists what to install" {
    PATH="/usr/bin:/bin"
    command -v apt-get >/dev/null && skip "apt-get in the test image"
    run main --dry-run
    [ "$status" -eq 1 ]
    [[ "$output" == *"apt-get not found"*"nmap"*"RedZone"* ]]
}

@test "a binary without a pin for this arch stops before any install" {
    fake apt-get
    _KRAKEN_ARCH=riscv64 run main --dry-run
    [ "$status" -eq 1 ]
    [[ "$output" == *"no pinned download for subfinder on riscv64"* ]]
    [[ "$output" != *"would run"* ]]
}

@test "not root and no --dry-run: refused" {
    _KRAKEN_EUID=1000 run main
    [ "$status" -eq 1 ]
    [[ "$output" == *"run as root"* ]]
}
