#!/usr/bin/env bash
# Record the command line at the privilege boundary; never run a package manager.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
# shellcheck source=lib/ubuntu.sh
source lib/ubuntu.sh
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export LOG="$tmp/apt"
cat >"$tmp/env" <<'SH'
#!/bin/sh
printf '%s\n' "$*" >>"$LOG"
SH
chmod +x "$tmp/env"
ln -s env "$tmp/sudo"
(
	export PATH="$tmp"
	APT_LOCK_TIMEOUT=82 APT_UPDATE_TIMEOUT=2m ubuntu_update
	ubuntu_install_base --no-remove docker.io
	ubuntu_upgrade
)
grep -F 'DEBIAN_FRONTEND=noninteractive timeout 2m apt-get' "$LOG"
grep -F 'DPkg::Lock::Timeout=82' "$LOG" | grep -F 'update --error-on=any'
grep -E 'install -y autojump .*zsh-syntax-highlighting --no-remove docker.io$' "$LOG"
grep -F -- '-y dist-upgrade' "$LOG"
grep -F -- '-y autoremove' "$LOG"
[[ $(wc -l <"$LOG") -eq 4 ]]
echo 'Ubuntu package tests passed'
