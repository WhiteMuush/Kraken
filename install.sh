#!/usr/bin/env bash
# install.sh - native install for Kraken, driven by box.conf. The same list
# feeds the RedZone box, so both installs match. Pinned only, fail loud.

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
readonly SCRIPT_DIR
# shellcheck source=lib/base.sh
source "${SCRIPT_DIR}/lib/base.sh"

BOX_CONF="${BOX_CONF:-${SCRIPT_DIR}/box.conf}"
DRY_RUN=0
TMP_DIR=""

# box_value <file> <key>: the value of the first "key=..." line, or empty.
box_value() {
    local file="$1" key="$2" line
    while IFS= read -r line || [[ -n "${line}" ]]; do
        line="${line%%#*}"
        if [[ "${line}" =~ ^${key}=(.*)$ ]]; then
            printf '%s' "${BASH_REMATCH[1]}"
            return 0
        fi
    done < "${file}"
}

# binary_spec <name> <arch>: "<url> <sha256> <member>", the same pin as
# RedZone's lib/binaries.sh. Bump both together.
binary_spec() {
    case "$1/$2" in
        subfinder/amd64) echo "https://github.com/projectdiscovery/subfinder/releases/download/v2.17.0/subfinder_2.17.0_linux_amd64.zip a39c3e5c7a26ef3c430915c4d6cbf7716a00f26769a75e9405aba796142eba37 subfinder" ;;
        subfinder/arm64) echo "https://github.com/projectdiscovery/subfinder/releases/download/v2.17.0/subfinder_2.17.0_linux_arm64.zip 24913d49dddc1d3a5e99a4a7580da5be980959b9415b96f52c4f7f4124392190 subfinder" ;;
        *) return 1 ;;
    esac
}

# host_arch: Debian name of this machine's CPU architecture.
host_arch() {
    if [[ -n "${_KRAKEN_ARCH:-}" ]]; then
        printf '%s' "${_KRAKEN_ARCH}"
        return 0
    fi
    case "$(uname -m)" in
        x86_64)        printf amd64 ;;
        aarch64|arm64) printf arm64 ;;
        *)             uname -m ;;
    esac
}

# run_cmd <cmd...>: execute, or just print under --dry-run.
run_cmd() {
    if (( DRY_RUN )); then
        log_info "would run: $*"
    else
        "$@"
    fi
}

check_binaries() {
    local name arch
    arch="$(host_arch)"
    for name in $(box_value "${BOX_CONF}" binaries); do
        binary_spec "${name}" "${arch}" >/dev/null \
            || die "no pinned download for ${name} on ${arch}: add it to binary_spec in install.sh"
    done
}

check_apt() {
    command -v apt-get >/dev/null 2>&1 && return 0
    die "apt-get not found. Install these Debian packages with your package manager: $(box_value "${BOX_CONF}" packages)
    subfinder: https://github.com/projectdiscovery/subfinder/releases. Or run Kraken in its RedZone box, on any distribution."
}

install_packages() {
    local pkgs
    pkgs="$(box_value "${BOX_CONF}" packages)"
    # curl and certificates fetch the pinned binaries; python3 unpacks the zips.
    [[ -z "$(box_value "${BOX_CONF}" binaries)" ]] || pkgs="${pkgs} curl ca-certificates python3"
    [[ -n "${pkgs// /}" ]] || return 0
    log_step "Installing Debian packages: ${pkgs}"
    run_cmd apt-get update || die "apt-get update failed"
    # shellcheck disable=SC2086  # the package list is a deliberate word split
    run_cmd env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends ${pkgs} \
        || die "apt-get failed for: ${pkgs}"
}

# install_zip <name>: the pinned zip, checked, its binary installed 0755.
# A matching checksum stamp means it is already there.
install_zip() {
    local name="$1" url sha member stamp="/usr/local/share/kraken/$1.sha256"
    read -r url sha member <<< "$(binary_spec "${name}" "$(host_arch)")"
    if [[ -x "/usr/local/bin/${name}" && "$(cat "${stamp}" 2>/dev/null)" == "${sha}" ]]; then
        log_success "${name} already installed"
        return 0
    fi
    log_step "Installing ${name} from ${url}"
    if (( DRY_RUN )); then
        log_info "would download ${url}, check sha256 ${sha}, install /usr/local/bin/${name}"
        return 0
    fi
    [[ -n "${TMP_DIR}" ]] || TMP_DIR="$(mktemp -d)"
    curl -fsSLo "${TMP_DIR}/${name}.zip" "${url}" || die "download failed: ${url}"
    printf '%s  %s\n' "${sha}" "${TMP_DIR}/${name}.zip" | sha256sum -c --quiet - \
        || die "checksum mismatch for ${name}: refusing to install"
    python3 -I -m zipfile -e "${TMP_DIR}/${name}.zip" "${TMP_DIR}/${name}.d" || die "cannot unpack ${name}"
    install -m 0755 -- "${TMP_DIR}/${name}.d/${member}" "/usr/local/bin/${name}"
    mkdir -p -- "${stamp%/*}"
    printf '%s\n' "${sha}" > "${stamp}"
}

install_binaries() {
    local name
    for name in $(box_value "${BOX_CONF}" binaries); do
        install_zip "${name}"
    done
}

cleanup() {
    if [[ -n "${TMP_DIR}" ]]; then
        rm -rf -- "${TMP_DIR}"
    fi
}

main() {
    trap cleanup EXIT
    [[ "${1:-}" != --dry-run ]] || DRY_RUN=1
    if (( ! DRY_RUN )); then
        (( ${_KRAKEN_EUID:-${EUID}} == 0 )) \
            || die "run as root for the Debian packages (sudo ./install.sh), or use --dry-run"
        # Root run: never trust a caller's PATH.
        PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
    fi
    check_binaries
    check_apt
    install_packages
    install_binaries
    log_success "Kraken tools installed. Run: ./kraken.sh"
}

# Sourced by the test suite: run main only when executed directly.
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi
