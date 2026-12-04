#!/usr/bin/env bash
# lib/menu.sh - banner, main menu, configuration panel and the session prompt.
# Entries only call cmd_<module>; inputs are asked by the command itself.

if [[ -n "${KRAKEN_MENU_LOADED:-}" ]]; then
    return 0
fi
KRAKEN_MENU_LOADED=1

read -r -d '' KRAKEN_ASCII_ART <<'EOF' || true
⠀⠀⠀⠀⠀⠀⠀⠀⠀⣀⣤⣴⣶⣤⣄⠀⠀⠀⠀⠀⠀⠀⠀⠀
⠀⠀⠀⠀⣠⡤⣤⣄⣾⣿⣿⣿⣿⣿⣿⣷⣠⣀⣄⡀⠀⠀⠀⠀
⠀⠀⠀⠀⠙⠀⠈⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⡿⣬⡿⠀⠀⠀⠀
⠀⠀⠀⠀⠀⢀⣼⠟⢿⣿⣿⣿⣿⣿⣿⡿⠘⣷⣄⠀⠀⠀⠀⠀
⣰⠛⠛⣿⢠⣿⠋⠀⠀⢹⠻⣿⣿⡿⢻⠁⠀⠈⢿⣦⠀⠀⠀⠀
⢈⣵⡾⠋⣿⣯⠀⠀⢀⣼⣷⣿⣿⣶⣷⡀⠀⠀⢸⣿⣀⣀⠀⠀
⢾⣿⣀⠀⠘⠻⠿⢿⣿⣿⣿⣿⣿⣿⣿⣿⣷⣶⠿⣿⡁⠀⠀⠀
⠈⠙⠛⠿⠿⠿⢿⣿⡿⣿⣿⡿⢿⣿⣿⣿⣷⣄⠀⠘⢷⣆⠀⠀
⠀⠀⠀⠀⠀⢠⣿⠏⠀⣿⡏⠀⣼⣿⠛⢿⣿⣿⣆⠀⠀⣿⡇⡀
⠀⠀⠀⠀⢀⣾⡟⠀⠀⣿⣇⠀⢿⣿⡀⠈⣿⡌⠻⠷⠾⠿⣻⠁
⠀⠀⣠⣶⠟⠫⣤⠀⠀⢸⣿⠀⣸⣿⢇⡤⢼⣧⠀⠀⠀⢀⣿⠀
⠀⣾⡏⠀⡀⣠⡟⠀⠀⢀⣿⣾⠟⠁⣿⡄⠀⠻⣷⣤⣤⡾⠋⠀
⠀⠙⠷⠾⠁⠻⣧⣀⣤⣾⣿⠋⠀⠀⢸⣧⠀⠀⠀⠉⠁⠀⠀⠀
⠀⠀⠀⠀⠀⠀⠈⠉⠉⠹⣿⣄⠀⠀⣸⡿⠀⠀⠀⠀⠀⠀⠀⠀
⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠙⠛⠿⠟⠛⠁⠀⠀⠀⠀⠀⠀⠀⠀
EOF


_menu_panel() {
    cat <<PANEL
${BOLD}${MAGENTA}▄ •▄ ▄▄▄   ▄▄▄· ▄ •▄ ▄▄▄ . ▐ ▄
${BOLD}${MAGENTA}█▌▄▌▪▀▄ █·▐█ ▀█ █▌▄▌▪▀▄.▀·•█▌▐█
${BOLD}${MAGENTA}▐▀▀▄·▐▀▀▄ ▄█▀▀█ ▐▀▀▄·▐▀▀▪▄▐█▐▐▌
${BOLD}${MAGENTA}▐█.█▌▐█•█▌▐█ ▪▐▌▐█.█▌▐█▄▄▌██▐█▌
${BOLD}${MAGENTA}·▀  ▀.▀  ▀ ▀  ▀ ·▀  ▀ ▀▀▀ ▀▀ █▪${RESET}

${BOLD}${KRAKEN_NAME} v${KRAKEN_VERSION}${RESET}
Creator: ${CYAN}Melvin PETIT${RESET}
${DIM}Recon, scanning, enumeration and reporting${RESET}
${GREEN}${BOLD}[+]${RESET} ${GREEN}Use only on authorized targets${RESET}

Session: ${GREEN}${KRAKEN_SESSION_NAME:-none}${RESET}
PANEL
    local i=0 entry
    printf '\n'
    for entry in "${KR_MODULES[@]}"; do
        i=$((i + 1))
        printf '  %s[%d]%s %s\n' "${CYAN}" "${i}" "${RESET}" "${entry#*|}"
    done
    printf '  %s[C]%s Configuration\n  %s[Q]%s Quit\n' "${YELLOW}" "${RESET}" "${RED}" "${RESET}"
}

# The art on the left, the panel on the right; all on stderr (screen only).
menu_banner() {
    local -a art panel
    local i n width=0 line
    mapfile -t art <<< "${KRAKEN_ASCII_ART}"
    mapfile -t panel < <(_menu_panel)
    for line in "${art[@]}"; do (( ${#line} > width )) && width=${#line}; done
    n=$(( ${#art[@]} > ${#panel[@]} ? ${#art[@]} : ${#panel[@]} ))
    for (( i = 0; i < n; i++ )); do
        printf '   %s%-*s%s    %s\n' "${MAGENTA}" "${width}" "${art[i]:-}" "${RESET}" "${panel[i]:-}" >&2
    done
}

menu_config() {
    local tool
    {
        printf '\n%sSession%s\n  Name   : %s\n  Folder : %s\n' "${CYAN}" "${RESET}" "${KRAKEN_SESSION_NAME}" "${KRAKEN_OUTPUT_DIR}"
        printf '\n%sSessions in %s%s\n' "${CYAN}" "${KRAKEN_BASE_DIR}" "${RESET}"
        session_list | sed 's/^/  /'
        printf '\n%sTools%s\n' "${CYAN}" "${RESET}"
        for tool in nmap dig whois subfinder ping openssl curl; do
            if command -v "${tool}" >/dev/null 2>&1; then
                printf '  %s[+]%s %s\n' "${GREEN}" "${RESET}" "${tool}"
            else
                printf '  %s[x]%s %s %s(./install.sh)%s\n' "${RED}" "${RESET}" "${tool}" "${DIM}" "${RESET}"
            fi
        done
    } >&2
}

# menu_session: an existing name continues it, a new one creates it.
menu_session() {
    local name
    printf '%sExisting sessions:%s\n' "${CYAN}" "${RESET}" >&2
    session_list | head -5 | sed 's/^/  /' >&2
    name="$(ask 'Session name' "$(session_default)")"
    while ! valid_session "${name}"; do
        log_error "invalid session name: ${name} (letters, digits, _ and - only)"
        name="$(ask 'Session name' "$(session_default)")"
    done
    session_use "${name}"
    log_success "Session: ${KRAKEN_SESSION_NAME}"
}

_menu_pause() { read -rp "${DIM}Press Enter to continue...${RESET}" _ || exit 0; }

# kr_module <n>: the command name of the n-th module.
kr_module() { local e="${KR_MODULES[$1 - 1]}"; printf '%s' "${e%%|*}"; }

# The action runs in a subshell, so a die or a Ctrl+C returns to the menu.
menu_loop() {
    local choice
    trap 'printf "\n" >&2' INT
    menu_session
    while true; do
        [[ -t 1 ]] && clear
        menu_banner
        read -rp "$(whoami)@Kraken:~\$ " choice || exit 0
        case "${choice,,}" in
            [1-5]) ( "cmd_$(kr_module "${choice}")" ) || true ;;
            c)     menu_config ;;
            q)     log_step "Shutting down Kraken..."; return 0 ;;
            "")    continue ;;
            *)     log_error "Invalid option: ${choice}" ;;
        esac
        _menu_pause
    done
}
