# Contributing to Kraken

Thanks for your interest in extending Kraken. This document explains how
to set up a local environment, the conventions the code follows, and the
checklist a pull request is expected to satisfy.

## Local setup

```bash
git clone https://github.com/WhiteMuush/kraken.git
cd kraken
chmod +x kraken.sh
./kraken.sh --help
```

Optional but recommended for local checks:

```bash
sudo apt install shellcheck
```

## Repository layout

```
kraken.sh                # entry point: menu, or one module command
install.sh               # native install from box.conf
lib/
  base.sh                # colors, logging, validation, nmap fallback
  session.sh             # session folders
  menu.sh                # banner, menu, configuration panel
  cmd/                   # common + one file per module
tests/                   # bats, one file per lib file
docs/
  ARCHITECTURE.md
  ADDING_A_MODULE.md
  CHANGELOG.md
```

See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) for the boot sequence
and how modules cooperate. To add a new tool or module, follow
[docs/ADDING_A_MODULE.md](docs/ADDING_A_MODULE.md).

## Coding conventions

- Shebang: `#!/usr/bin/env bash`
- **`set -euo pipefail`** in the entry point. A command that may fail is
  checked explicitly (`tool || rc=$?`, `grep ... || true`). The menu runs each
  module in a subshell, so a failure returns to the menu.
- Always double-quote variable expansions: `"${target}"`, never `$target`.
- Indent with 4 spaces, LF line endings, UTF-8 (enforced by
  `.editorconfig`).
- Function names: `snake_case`; a module's entry is `cmd_<module>`, its
  helpers `<module>_<action>` (`recon_dns`).
- Global variables: `KRAKEN_*` prefix (`KRAKEN_OUTPUT_DIR`,
  `KRAKEN_SESSION_NAME`).
- Library files guard against double-sourcing:

  ```bash
  if [[ -n "${KRAKEN_MODULE_FOO_LOADED:-}" ]]; then
      return 0
  fi
  KRAKEN_MODULE_FOO_LOADED=1
  ```

- Log via `log_step / log_info / log_warn / log_error / log_success`
  (stderr and the session log), never `echo -e "${RED}..."`.
- Ask via `require` (validated) or `ask`.
- External tools: list them in `box.conf`, check them with `need`. No install
  at run time.

## ShellCheck

CI runs `shellcheck -x` with `--severity=warning` and excludes only
`SC1091` (sourcing through `${KRAKEN_ROOT}/lib/...`). A variable read by
another file gets `# shellcheck disable=SC2034` with the reason.

**Do not** silence other warnings. In particular, the common ones to
avoid are:

| Code   | Avoid                              | Prefer                                      |
|--------|------------------------------------|---------------------------------------------|
| SC2155 | `local var="$(cmd)"`               | `local var; var="$(cmd)"`                   |
| SC2086 | `$var` unquoted                    | `"${var}"`                                  |
| SC2164 | `cd "$dir"; ...`                   | `cd "$dir" \|\| return 1`                   |
| SC2207 | `arr=($(cmd))`                     | `mapfile -t arr < <(cmd)`                   |

## Pull request checklist

Before opening a PR:

1. `bats tests/` passes (or `podman run --rm -v "$PWD:/code:Z" -w /code bats/bats:1.14.0 tests/`).
2. `shellcheck -x --severity=warning -e SC1091 kraken.sh install.sh lib/*.sh lib/cmd/*.sh` passes.
3. New external tools are in `box.conf` and checked with `need`.
4. New functions follow `cmd_<module>` and `<module>_<action>`.
5. README / docs updated if user-visible behavior changed.
6. The PR description references the related issue (if any) and
   includes a short test plan.

## Commit messages

Follow [Conventional Commits](https://www.conventionalcommits.org/):
`feat:`, `fix:`, `refactor:`, `docs:`, `ci:`, `chore:`.

Examples:

```
feat: add naabu integration to scan module
fix: report a failed whois as a failure
docs: clarify the session layout in ARCHITECTURE.md
```

## License

By contributing, you agree that your contributions will be licensed
under the [MIT License](LICENSE).
