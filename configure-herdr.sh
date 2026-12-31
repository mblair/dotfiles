#!/usr/bin/env bash
# Shared by macOS, Coder and the personal VPS.
set -euo pipefail
dotfiles=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
config=${XDG_CONFIG_HOME:-$HOME/.config}
mkdir -p "$config/herdr"
ln -sfn "$dotfiles/herdr-config.toml" "$config/herdr/config.toml"
if [[ ${1:-} == --config-only ]]; then
	exit 0
fi

# macOS uses Homebrew. The installer also works inside a running Linux session.
if [[ $(uname -s) == Linux ]]; then
	curl -fsSL https://herdr.dev/install.sh | sh
fi

mkdir -p "$config/opencode" ~/.cursor ~/.codex ~/.gemini/config
for integration in claude codex cursor opencode antigravity-cli; do
	herdr integration install "$integration"
done
