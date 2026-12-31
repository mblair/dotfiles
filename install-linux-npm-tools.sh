#!/usr/bin/env bash

set -euo pipefail

case "${1:-}" in
coder) ;; # Keep the registry and prefix supplied by the workspace.
vps) export NPM_CONFIG_PREFIX="$HOME/.local" ;;
*)
	echo "Usage: $0 coder|vps" >&2; exit 2
	;;
esac

npm install -g --no-audit --no-fund npm@latest
hash -r

if [[ $1 == coder ]]; then
	# Interrupted npm upgrades can leave temporary directories blocking a rename.
	prefix=$(npm prefix -g)
	[[ $prefix == /* && $prefix != / ]] || exit 1
	modules="$prefix/lib/node_modules"
	rm -rf "$modules"/.opencode-ai-* "$modules"/.gnomon-* \
		"$modules"/.openai-* "$modules"/.google-* "$modules"/@openai/.codex-* 2>/dev/null || true
fi

# OpenCode selects its platform binary at install time. npm 12 requires opt-in.
flags=(-g --no-audit --no-fund)
version=$(npm --version)
if ((${version%%.*} >= 12)); then
	flags+=(--allow-scripts=opencode-ai)
fi
npm install "${flags[@]}" opencode-ai@latest gnomon@latest @openai/codex@latest \
	@earendil-works/pi-coding-agent@latest ccusage@latest
opencode --version
