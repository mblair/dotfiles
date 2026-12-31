#!/usr/bin/env bash

set -euo pipefail
case "${1:-}" in
mac | coder)
	if gh extension list | grep -F 'github/gh-stack' >/dev/null; then
		gh extension upgrade stack
	else
		gh extension install github/gh-stack
	fi
	;;
vps)
	# The VPS uses SSH for Git and has no persistent GitHub CLI login.
	dir=${XDG_DATA_HOME:-$HOME/.local/share}/gh/extensions/gh-stack
	mkdir -p "$dir"
	tmp=$(mktemp "$dir/gh-stack.XXXXXX")
	trap 'rm -f "$tmp"' EXIT
	arch=$(dpkg --print-architecture)
	curl -fsSL --retry 3 "https://github.com/github/gh-stack/releases/latest/download/linux-$arch" -o "$tmp"
	chmod 755 "$tmp"
	mv "$tmp" "$dir/gh-stack"
	;;
*)
	echo "Usage: $0 mac|coder|vps" >&2; exit 2
	;;
esac
gh stack --version
