<!--
Thanks for contributing to Kraken!
Read CONTRIBUTING.md and docs/ADDING_A_MODULE.md before opening a PR.
-->

## Summary

<!-- One or two sentences: what does this PR change, and why? -->

## Type of change

- [ ] Bug fix
- [ ] New module / tool integration
- [ ] Refactor / cleanup
- [ ] Documentation
- [ ] CI / tooling

## Checklist

- [ ] `bats tests/` passes
- [ ] `shellcheck -x` passes (only SC1091 excluded)
- [ ] Module entries are `cmd_<module>`, helpers `<module>_<action>`
- [ ] Logs go through `log_*`, input through `require` / `ask`
- [ ] New external tools are in `box.conf` and checked with `need`
- [ ] README / docs updated if user-facing behavior changed

## Test plan

<!-- How did you verify the change? Sample command, target used, expected output... -->

## Related issues

<!-- Closes #... -->
