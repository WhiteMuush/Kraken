# Adding a module

1. **Tools.** Add the Debian packages to `packages=` in `box.conf`. A tool not
   in Debian needs a pinned download, in RedZone `lib/binaries.sh` and in
   `binary_spec` of `install.sh`, same URL and SHA-256.
2. **Command.** Create `lib/cmd/<name>.sh` with `cmd_<name>`. Copy the shape of
   `cmd_scan`: `parse_opts "$@"`, `require`, `need`, `open_session`, a folder
   `${KRAKEN_OUTPUT_DIR}/<name>_<target>`, the steps, a closing log line.
3. **Wire it.** Source the file in `kraken.sh`, add the name to its `case`, and
   add `"<name>|<Label>"` to `KR_MODULES` in `lib/cmd/common.sh` (menu order).
   The menu accepts numbers 1 to 5 today: widen the `[1-5]` pattern in
   `lib/menu.sh`.
4. **Report.** If the module writes findings, add a section in `lib/cmd/report.sh`.
5. **Tests.** Add `tests/<name>.bats`: `fake <tool>` records the arguments;
   check the files written, a failure reported, a missing tool.
6. A new option needs a validator in `lib/base.sh` and a branch in `parse_opts`.
