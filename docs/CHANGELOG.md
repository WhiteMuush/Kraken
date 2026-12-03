# Changelog

## [2.0.0]

### Changed
- Every menu entry is also a command: `kraken recon|scan|web|vuln|report
  [--target] [--url] [--port] [--session]`, plus `kraken sessions`.
- Code reorganized: `lib/base.sh`, `lib/session.sh`, `lib/cmd/*.sh`,
  `lib/menu.sh`. `core`, `logger`, `installer`, `ui` and `lib/modules/` are gone.
- Sessions: one prompt in the menu, `--session` or `KRAKEN_SESSION` for
  commands. In a RedZone box they go to `$REDZONE_DATA/kraken_output`.
- A failed tool is reported and the command returns non-zero.

### Added
- `install.sh`: native install from `box.conf` (apt), subfinder 2.17.0 pinned by SHA-256.
- `vuln --port` for the TLS check. URL, port and session name validation.
- bats tests for every module.

### Removed
- `requirements.txt` (20 tools Kraken never called), `ensure_repo`.
- Fallbacks to `host`, `nslookup` and a `/dev/tcp` port scan: the tools come from box.conf.

### Fixed
- subfinder, ping and openssl are now in the box.
- The report no longer prints `0` twice when a count is empty.

## [1.2.0]

Session log file, AAAA/TXT/CNAME records, parallel path probing, Markdown
report, target validation, `.shellcheckrc`.
