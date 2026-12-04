# Architecture

```
kraken.sh            entry point
install.sh           native install from box.conf
box.conf             Debian packages and the pinned subfinder
lib/base.sh          colors, log_* (mirrored to kraken.log), die, ask, need, valid_*, safe_nmap
lib/session.sh       KRAKEN_BASE_DIR, session_use, session_default, session_list
lib/cmd/common.sh    KR_MODULES registry, parse_opts, require, open_session, finish
lib/cmd/recon.sh     cmd_recon
lib/cmd/scan.sh      cmd_scan
lib/cmd/web.sh       cmd_web
lib/cmd/vuln.sh      cmd_vuln
lib/cmd/report.sh    cmd_report
lib/menu.sh          menu_loop, menu_session, menu_config
```

## Flow

1. `kraken.sh` sources the libraries, then either opens the menu or runs `cmd_<module>`.
2. Menu: `menu_session` picks or creates the session once; each pick runs
   `cmd_<module>` in a subshell, so a failure or `Ctrl+C` returns to the menu.
3. `cmd_<module>`: `parse_opts` validates every option, `require` asks for what
   is missing, `need` checks the tools, `open_session` creates the folder, then
   the steps run. A failed step is logged and makes the command return 1.

## Session layout

```
$KRAKEN_BASE_DIR/<session>/
  kraken.log                  every log line, timestamped, no colors
  recon_<target>/             dns_records.txt subdomains.txt whois.txt reverse_dns.txt
  scan_<target>/              nmap_quick.txt nmap_services.txt
  web_<host_port_path>/       headers.txt directories.txt technologies.txt robots.txt
  vuln_<target>/              findings.txt ssl_cert.txt
  REPORT_<stamp>.txt / .md
```

## Rules

- No install at run time: tools come from `box.conf`.
- stdout carries data, logs go to stderr (and to `kraken.log`).
- Exit codes: 0 success, 1 failure or invalid input, 2 bad usage, nmap's own code for a scan.
