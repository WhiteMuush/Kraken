#!/usr/bin/env bash
# Kraken - recon, scanning, web enumeration, light vulnerability checks and
# reporting. No argument opens the menu; otherwise one module runs.

set -euo pipefail

KRAKEN_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
readonly KRAKEN_ROOT

# shellcheck source=lib/base.sh
source "${KRAKEN_ROOT}/lib/base.sh"
# shellcheck source=lib/session.sh
source "${KRAKEN_ROOT}/lib/session.sh"
# shellcheck source=lib/cmd/common.sh
source "${KRAKEN_ROOT}/lib/cmd/common.sh"
# shellcheck source=lib/cmd/recon.sh
source "${KRAKEN_ROOT}/lib/cmd/recon.sh"
# shellcheck source=lib/cmd/scan.sh
source "${KRAKEN_ROOT}/lib/cmd/scan.sh"
# shellcheck source=lib/cmd/web.sh
source "${KRAKEN_ROOT}/lib/cmd/web.sh"
# shellcheck source=lib/cmd/vuln.sh
source "${KRAKEN_ROOT}/lib/cmd/vuln.sh"
# shellcheck source=lib/cmd/report.sh
source "${KRAKEN_ROOT}/lib/cmd/report.sh"
# shellcheck source=lib/menu.sh
source "${KRAKEN_ROOT}/lib/menu.sh"

usage() {
    cat <<'USAGE'
Kraken - recon, scanning, enumeration and reporting

  kraken                                   open the interactive menu
  kraken recon  --target <domain|ip>       DNS, subdomains, WHOIS, reverse DNS
  kraken scan   --target <domain|ip>       nmap: top 100 ports, then services
  kraken web    --url <url>                headers, common paths, technologies
  kraken vuln   --target <host> [--port n] TLS certificate, methods, headers
  kraken report                            text and Markdown report
  kraken sessions                          list the sessions

Every module takes --session <name>; default: $KRAKEN_SESSION, else session_<date>.
Results: $KRAKEN_BASE_DIR, else $REDZONE_DATA/kraken_output, else ./kraken_output.
Authorized targets only.
USAGE
}

main() {
    local cmd="${1:-}"
    case "${cmd}" in
        "")             menu_loop; return ;;
        -h|--help|help) usage; return ;;
        -v|--version)   printf '%s v%s\n' "${KRAKEN_NAME}" "${KRAKEN_VERSION}"; return ;;
        sessions)       session_list; return ;;
        recon|scan|web|vuln|report) shift; "cmd_${cmd}" "$@" ;;
        *)              usage >&2; usage_err "unknown command: ${cmd}" ;;
    esac
}

main "$@"
