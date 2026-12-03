# tests/helper.bash - shared setup: load the libs, a temp PATH for fake tools.

# kr_setup <lib...>: source lib/<name>.sh in order (cmd/x for a module).
kr_setup() {
    KRAKEN_ROOT="$(cd "$(dirname "${BATS_TEST_FILENAME}")/.." && pwd -P)"
    export KRAKEN_ROOT TERM="${TERM:-xterm}"
    local lib
    for lib in "$@"; do
        # shellcheck source=/dev/null
        source "${KRAKEN_ROOT}/lib/${lib}.sh"
    done
    BIN="${BATS_TEST_TMPDIR}/bin" REC="${BATS_TEST_TMPDIR}/argv"
    mkdir -p "${BIN}"
    export KRAKEN_BASE_DIR="${BATS_TEST_TMPDIR}/out"
    cd "${BATS_TEST_TMPDIR}"
}

# fake <tool> [exit_code] [stdout]: records its argv, prints stdout, exits.
fake() {
    printf '#!/usr/bin/env bash\nprintf "%%s %%s\\n" "%s" "$*" >> "%s"\nprintf "%%b" %q\nexit %s\n' \
        "$1" "${REC}" "${3:-}" "${2:-0}" > "${BIN}/$1"
    chmod +x "${BIN}/$1"
    PATH="${BIN}:${PATH}"
}
