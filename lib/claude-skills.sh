#!/usr/bin/env bash
# Usage: bash lib/claude-skills.sh humanizer [ff-only]
set -euo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=../vcs.bash
source "$here/../vcs.bash"

root=${CLAUDE_SKILLS_ROOT:-$HOME/.claude/skills}
case ${1:-} in
humanizer)
	url=${HUMANIZER_REPO_URL:-https://github.com/blader/humanizer.git}
	dir=${HUMANIZER_DIR:-$root/humanizer}
	;;
avoid-ai-writing)
	url=${AVOID_AI_WRITING_REPO_URL:-https://github.com/conorbronsdon/avoid-ai-writing}
	dir=${AVOID_AI_WRITING_DIR:-$root/avoid-ai-writing}
	;;
*)
	echo "Expected humanizer or avoid-ai-writing" >&2; exit 2
	;;
esac
git_ensure_repo "$url" "$dir" "${2:-update}"
