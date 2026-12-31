My Dotfiles, for OS X and Ubuntu
================================

### Shared setup

`mac_update_things.sh` handles desktop tools. If present, it calls
`~/my_src/private/mac-update.sh` with `update` and later `summary`. The optional
`--resolve-clones` flag is forwarded to the update step. The public scripts
also work without that checkout.

`vcs.bash` contains Git operations. `update.sh` walks repositories and reports
results. Pass an absolute script path in `DOTFILES_UPDATE_HOOK` to customize it.
The hook receives `before-repo PREFIX` in each checkout and, when requested,
`recover-dirty PREFIX [PATH ...]` in this directory.

`lib/ubuntu.sh` and `lib/cli-tools.sh` provide package and CLI helpers to the
machine updaters. Source `zsh-common` after completion and PATH setup, or
`zsh-linux` on Linux. The latter includes the common file.

Run `mise run check` for ShellCheck and `mise run test` for local fixture tests.

### License

MIT. See [LICENSE](LICENSE) for details.
