#!/usr/bin/env bash
# Exercise the actual helper scripts with a disposable HOME and stub commands.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp" PATH="$tmp/bin:/usr/bin:/bin" LOG="$tmp/commands"
unset XDG_CONFIG_HOME XDG_DATA_HOME NPM_CONFIG_PREFIX
mkdir "$tmp/bin"
cat >"$tmp/bin/stub" <<'STUB'
#!/bin/bash
name=${0##*/}
echo "$name $*" >>"$LOG"
case "$name $*" in
"uname -s") echo "${OS:-Linux}" ;;
"npm --version") echo "${NPM_VERSION:-12}.0.0" ;;
"npm prefix -g") echo "$HOME/prefix" ;;
"npm install "*) echo "prefix=${NPM_CONFIG_PREFIX:-inherited}" >>"$LOG" ;;
"gh extension list") echo "${EXTENSION:-}" ;;
"dpkg --print-architecture") echo amd64 ;;
"curl "*gh-stack*) touch "${!#}" ;;
"curl "*) echo 'echo "installer $*" >>"$LOG"' ;;
esac
STUB
chmod +x "$tmp/bin/stub"
for name in uname npm opencode curl dpkg gh herdr agent-deck claude agy cursor-agent rex tailscale; do
	ln -s stub "$tmp/bin/$name"
done
# shellcheck source=lib/cli-tools.sh
source lib/cli-tools.sh

bash configure-herdr.sh --config-only
[[ -f $HOME/.config/herdr/config.toml && ! -e $LOG ]]
OS=Darwin bash configure-herdr.sh
[[ $(grep -c '^herdr integration install ' "$LOG") == 5 && $(grep -c '^curl ' "$LOG") == 0 ]]
bash configure-herdr.sh
grep -F 'curl -fsSL https://herdr.dev/install.sh' "$LOG"
grep -F 'herdr integration install antigravity-cli' "$LOG"

bash install_claude.sh
grep -F 'https://claude.ai/install.sh' "$LOG"
install_cli_tool mac agent-deck
install_cli_tool coder agent-deck
grep -Fx 'installer --non-interactive' "$LOG"
grep -Fx 'installer --non-interactive --skip-tmux-config' "$LOG"
: >"$LOG"
for tool in claude agy cursor-agent agent-deck rex tailscale; do
	install_cli_tool vps "$tool"
done
[[ $(wc -l <"$LOG") -eq 4 ]]
grep -Fx 'agent-deck update' "$LOG"

NPM_VERSION=11 bash install-linux-npm-tools.sh coder
grep -Fx 'prefix=inherited' "$LOG"
[[ $(grep -c allow-scripts "$LOG") == 0 ]]
bash install-linux-npm-tools.sh vps
grep -F 'prefix='"$HOME/.local" "$LOG"
grep -F -- '--allow-scripts=opencode-ai' "$LOG"

bash install-gh-stack.sh mac
EXTENSION=github/gh-stack bash install-gh-stack.sh coder
bash install-gh-stack.sh vps
grep -Fx 'gh extension install github/gh-stack' "$LOG"
grep -Fx 'gh extension upgrade stack' "$LOG"
[[ -x $HOME/.local/share/gh/extensions/gh-stack/gh-stack ]]

settings=$HOME/.gemini/antigravity-cli/settings.json
mkdir -p "$(dirname "$settings")"
echo '{"existing": true}' >"$settings"
chmod 640 "$settings"
bash configure-antigravity.sh
bash configure-antigravity.sh
python3 - "$settings" <<'PY'
import json, stat, sys
from pathlib import Path
p = Path(sys.argv[1])
assert json.loads(p.read_text()) == {"existing": True, "modelProvider": "gemini"}
assert stat.S_IMODE(p.stat().st_mode) == 0o640
PY
