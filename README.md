# Kraken

[![CI](https://github.com/WhiteMuush/kraken/actions/workflows/ci.yml/badge.svg)](https://github.com/WhiteMuush/kraken/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![PRs Welcome](https://img.shields.io/badge/PRs-welcome-brightgreen.svg)](CONTRIBUTING.md)
[![Shell: bash](https://img.shields.io/badge/Shell-bash%20%E2%89%A5%204.0-1f425f.svg)](https://www.gnu.org/software/bash/)
[![Wiki](https://img.shields.io/badge/docs-wiki-blue.svg)](https://github.com/WhiteMuush/Kraken/wiki)

**Kraken** chains reconnaissance, port scanning, web enumeration, vulnerability
checks and reporting, from an interactive menu or one command per module.
Every value is validated, every run lands in a named session folder, and a
failed tool is reported as a failure.

> 📖 Full docs (install, usage, per-module guides, configuration, output layout,
> extending) live in the **[Kraken Wiki](https://github.com/WhiteMuush/Kraken/wiki)**.
> This README is the quick overview.

<img width="989" height="684" alt="Kraken" src="https://github.com/user-attachments/assets/6363c6a6-8cf4-439e-8674-b516cf6876bc" />

## Quick start

```bash
git clone https://github.com/WhiteMuush/kraken.git
cd kraken
sudo ./install.sh                      # Debian, Ubuntu, Kali: the tools in box.conf
./kraken.sh                            # the menu
./kraken.sh recon --target example.com --session acme
./kraken.sh scan --target 10.0.0.5 --session acme
./kraken.sh report --session acme
```

`./install.sh --dry-run` shows what will be installed. On another
distribution it stops and lists the packages, or run Kraken through
[RedZone](#redzone). Without a raw socket, nmap falls back to a TCP connect scan.

## Modules

| Command | Menu | What it does |
|---------|------|--------------|
| `recon --target` | 1 | ping, DNS records (dig), subdomains (subfinder), WHOIS, reverse DNS |
| `scan --target` | 2 | nmap: top 100 ports, then service detection |
| `web --url` | 3 | HTTP headers, common paths, technology hints, robots.txt |
| `vuln --target [--port]` | 4 | TLS certificate, allowed methods, missing security headers |
| `report` | 5 | text and Markdown report of the session |
| `sessions` | | list the sessions |

Every module takes `--session <name>` (default `$KRAKEN_SESSION`, else
`session_<date>`). Sessions live in `$KRAKEN_BASE_DIR`, else
`$REDZONE_DATA/kraken_output`, else `./kraken_output`.

## Project layout

```
kraken.sh          entry point: menu, or one module command
install.sh         native install from box.conf
box.conf           the tools: Debian packages and pinned subfinder
lib/
  base.sh          colors, logging (+ session log), validation, nmap fallback
  session.sh       session folders
  menu.sh          banner, menu, configuration panel
  cmd/             common, recon, scan, web, vuln, report
tests/             bats, one file per lib file
docs/              ARCHITECTURE.md, ADDING_A_MODULE.md, CHANGELOG.md
```

## Requirements

Bash >= 4.4 and the tools in [box.conf](box.conf): nmap, dig, whois, ping,
openssl, curl, and [subfinder](https://github.com/projectdiscovery/subfinder)
2.17.0 (pinned by SHA-256). `install.sh` installs them all.

![Kraken demo](https://github.com/user-attachments/assets/3ce767ad-ea92-46a0-aee5-997fddabf5f1)

## Contributing

PRs, issues and module requests welcome. See [CONTRIBUTING.md](CONTRIBUTING.md)
for conventions and the checklist, and
[docs/ADDING_A_MODULE.md](docs/ADDING_A_MODULE.md) to add a new tentacle in a
few lines. Security issues go private via [SECURITY.md](SECURITY.md), not public
issues.

## License

[MIT](LICENSE). Use, modify and redistribute freely, keep the attribution to
Melvin PETIT / WhiteMuush.

## Disclaimer

For educational and authorized security testing only. Always get explicit
written permission before testing systems you do not own. The maintainers are
not responsible for misuse.

## Links

- Wiki: <https://github.com/WhiteMuush/Kraken/wiki>
- Linktree: <https://linktr.ee/melvinpetit>

## RedZone

[RedZone](https://github.com/WhiteMuush/RedZone) runs any toolkit or script in a fresh, hardened Debian box, on any Linux distro. It is optional and installed separately: Kraken never installs it and never asks for it.

- **Without RedZone**, `./kraken.sh` runs directly on your machine, as described above.
- **With RedZone**, Kraken runs isolated in a disposable container: non-root user, read-only system, no extra rights unless [`box.conf`](box.conf) declares them. Outputs stay on your machine in `~/.local/share/redzone/kraken/`.

[`box.conf`](box.conf) declares what the box needs (packages, tools, rights). Once [RedZone is installed](https://github.com/WhiteMuush/RedZone#quick-start-local-build):

```bash
cd /path/to/Kraken && redzone run .   # the first run registers the toolkit
redzone kraken                          # afterwards, from any folder
```

The box installs the same tools as `install.sh`, subfinder included (pinned by RedZone). Sessions go to `~/.local/share/redzone/kraken/kraken_output/`.
