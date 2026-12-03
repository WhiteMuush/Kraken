#!/usr/bin/env bash
# lib/cmd/web.sh - web enumeration with curl: headers, common paths,
# technologies, robots.txt. Source-only, after lib/cmd/common.sh.

if [[ -n "${KRAKEN_CMD_WEB_LOADED:-}" ]]; then
    return 0
fi
KRAKEN_CMD_WEB_LOADED=1

readonly KR_WEB_PATHS=(admin administrator login dashboard panel backup backups
    config api test dev phpinfo.php info.php .git .env)
KRAKEN_WEB_JOBS="${KRAKEN_WEB_JOBS:-8}"

# web_status <url>: the HTTP status code; curl's own status on a network error.
web_status() { curl -s -o /dev/null -w '%{http_code}' --max-time 5 "$1"; }

# web_slug <url>: example.com:8443/app -> example.com_8443_app, for a folder name.
web_slug() {
    local s="${1#*://}"
    s="${s//[\/:]/_}"
    while [[ "${s}" == *_ ]]; do s="${s%_}"; done
    printf '%s' "${s}"
}

# web_paths <url> <file>: probe the common paths, a few at a time, sorted.
web_paths() {
    local url="${1%/}" file="$2" path status
    printf '# Directory Scan - %s\n# Target: %s\n\n' "$(date)" "${url}" > "${file}"
    while IFS=$'\t' read -r status path; do
        case "${status}" in
            200) log_success "/${path} (HTTP 200)"; printf 'FOUND: /%s (HTTP %s)\n' "${path}" "${status}" ;;
            401) log_warn "/${path} (HTTP 401, auth required)"; printf 'AUTH: /%s (HTTP %s)\n' "${path}" "${status}" ;;
            403) log_warn "/${path} (HTTP 403, forbidden)"; printf 'FORBIDDEN: /%s (HTTP %s)\n' "${path}" "${status}" ;;
        esac
    done < <(
        for path in "${KR_WEB_PATHS[@]}"; do
            while (( $(jobs -rp | wc -l) >= KRAKEN_WEB_JOBS )); do wait -n || true; done
            { printf '%s\t%s\n' "$(web_status "${url}/${path}")" "${path}"; } &
        done
        wait
    ) >> "${file}"
}

# web_tech <url> <headers> <file>: CMS hints in the page, server headers.
web_tech() {
    local body
    body="$(curl -s --max-time 10 "$1")" || true
    {
        printf '# Technology Detection\n\n'
        grep -qi wordpress <<< "${body}" && echo "- WordPress detected"
        grep -qi drupal <<< "${body}" && echo "- Drupal detected"
        grep -qi joomla <<< "${body}" && echo "- Joomla detected"
        grep -iE '^(server|x-powered-by):' "$2" || true
    } > "$3"
}

cmd_web() {
    local dir status
    parse_opts "$@"
    require KR_URL 'URL, e.g. http://example.com' valid_url
    need curl || return 1
    open_session
    status="$(web_status "${KR_URL}")" || die "cannot reach ${KR_URL} (curl exit $?)"
    log_info "Server answered HTTP ${status}"
    dir="${KRAKEN_OUTPUT_DIR}/web_$(web_slug "${KR_URL}")"
    mkdir -p -- "${dir}"
    log_step "HTTP headers..."
    curl -s -I --max-time 10 "${KR_URL}" > "${dir}/headers.txt" || log_warn "no headers returned"
    log_step "Common paths (${KRAKEN_WEB_JOBS} at a time)..."
    web_paths "${KR_URL}" "${dir}/directories.txt"
    log_step "Technologies..."
    web_tech "${KR_URL}" "${dir}/headers.txt" "${dir}/technologies.txt"
    log_step "robots.txt..."
    curl -s --max-time 5 "${KR_URL%/}/robots.txt" > "${dir}/robots.txt" || true
    log_success "Web enumeration complete. Results: ${dir}"
}
