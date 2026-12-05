#!/usr/bin/env bash

set -xueo pipefail

export HOMEBREW_INSTALL_CLEANUP=1
export HOMEBREW_NO_ASK=1

_EMPLOYER="descript"
_RESOLVE_CLONES=false

_HERE=$(
	cd "$(dirname "$0")"
	pwd
)

while [[ $# -gt 0 ]]; do
	case "$1" in
	--resolve-clones)
		_RESOLVE_CLONES=true
		shift
		;;
	-h | --help)
		echo "Usage: $0 [--resolve-clones]"
		echo "  --resolve-clones    Run mise run resolve-clones -- -p ${_EMPLOYER} after update.sh"
		exit 0
		;;
	*)
		echo "Unknown argument: $1" >&2
		exit 1
		;;
	esac
done

# Shells can retain expired tokens after the saved gh login has been refreshed.
# Fall back only for rejected credentials, and only after verifying that login.
if command -v gh >/dev/null 2>&1 && [[ -n "${GH_TOKEN:-}${GITHUB_TOKEN:-}" ]]; then
	_gh_auth_error=$(gh api user --silent 2>&1) || {
		if [[ "${_gh_auth_error}" == *"HTTP 401"* ]] && env -u GH_TOKEN -u GITHUB_TOKEN gh api user --silent >/dev/null 2>&1; then
			echo "Exported GitHub credentials were rejected; using the saved gh login for this update."
			unset GH_TOKEN GITHUB_TOKEN
		fi
	}
	unset _gh_auth_error
fi

list_wedged_employer_clones() {
	_outer_dir=~/"${_EMPLOYER}"_src
	[[ -d "${_outer_dir}" ]] || return 0

	for _clone_path in "${_outer_dir}"/"${_EMPLOYER}" "${_outer_dir}"/"${_EMPLOYER}"-*; do
		[[ -d "${_clone_path}" ]] || continue
		git -C "${_clone_path}" rev-parse --is-inside-work-tree &>/dev/null || continue

		_git_dir=$(git -C "${_clone_path}" rev-parse --git-dir 2>/dev/null) || continue
		_reason=""
		if [[ -d "${_clone_path}/${_git_dir}/rebase-merge" ]] || [[ -d "${_clone_path}/${_git_dir}/rebase-apply" ]]; then
			_reason="rebase"
		elif [[ -f "${_clone_path}/${_git_dir}/MERGE_HEAD" ]]; then
			_reason="merge"
		elif [[ -f "${_clone_path}/${_git_dir}/CHERRY_PICK_HEAD" ]]; then
			_reason="cherry-pick"
		elif [[ -f "${_clone_path}/${_git_dir}/REVERT_HEAD" ]]; then
			_reason="revert"
		elif [[ -f "${_clone_path}/${_git_dir}/BISECT_LOG" ]]; then
			_reason="bisect"
		elif [[ -n "$(git -C "${_clone_path}" diff --name-only --diff-filter=U)" ]]; then
			_reason="unmerged paths"
		fi

		if [[ -n "${_reason}" ]]; then
			printf "%s\t%s\n" "$(basename "${_clone_path}")" "${_reason}"
		fi
	done
}

# pnpm's global virtual store symlinks every mise npm:* install into
# ~/Library/pnpm/store. Anything that wipes that store (e.g. mac-cleanup's
# "pnpm Store" target) leaves the shims dangling; force-reinstall only those.
repair_broken_mise_npm_tools() {
	local _tool _dir _bin _target
	mise ls --current 2>/dev/null | awk '$1 ~ /^npm:/ {print $1}' | sort -u | while read -r _tool; do
		_dir=$(mise where "${_tool}" 2>/dev/null) || continue
		for _bin in "${_dir}"/bin/*; do
			[[ -f "${_bin}" ]] || continue
			# Valid executables may not be pnpm shims; grep's no-match status is expected.
			_target=$(grep -o 'cmd-shim-target=.*' "${_bin}" | cut -d= -f2-) || continue
			if [[ -n "${_target}" && ! -e "${_target}" ]]; then
				echo "${_tool}: broken shim (${_target} missing), reinstalling" >&2
				mise install --force "${_tool}" || true
				break
			fi
		done
	done
}

#TODO: break these all up into functions, make them individually addressable

export PATH=/usr/local/bin:$PATH
if [[ $(which gem) == "$HOME/.rbenv/shims/gem" ]]; then
	gem update --system
	gem update
	gem install showoff exifr pry pygments.rb lolcat bundler
	gem cleanup --quiet
fi

if command -v docker >/dev/null 2>&1; then
	if [[ "$(du -ms ~/Library/Containers/com.docker.docker | awk '{print $1}')" -gt 25000 ]]; then
		docker rmi -f "$(docker images -q)" || true
	fi
fi

#easy_install -U setuptools
#pip install -U pip
#pip install -U autopep8 virtualenv howdoi ramlfications pockyt proselint
#pip freeze | cut -d= -f1 | xargs pip install -U

# Run machine-wide updates outside the caller's project.
cd "$HOME"
brew update

#brew install node || brew upgrade node
#npm install -g grunt-cli redis-dump rickshaw jquery bootstrap react underscore d3 coffee-script js-yaml how2 eslint create-react-app parsimmon exif standard standard-format write-good fast-cli prettier js-beautify hyperapp wunderline ndb bash-language-server public-ip-cli corona-cli

"${_HERE}"/install.sh
# ${_HERE}/python.sh

#rm -rf ~/.emacs.d
#mkdir -p ~/.emacs.d/; ln -s ${_HERE}/init.el ~/.emacs.d
#/usr/local/bin/emacs --daemon

#brew tap caskroom/fonts

for _pkg in bash git git-extras gnu-sed gnupg irssi jq s3cmd shellcheck ssh-copy-id ripgrep tmux wget zsh findutils ghi nginx postgresql redis wget gifsicle zsh-completions wifi-password cowsay jid mtr ccat watch go gh httpstat clang-format ctop pngcheck curl git-lfs telnet pgformatter moreutils azure-cli llvm imagemagick wireguard-tools iperf3 swiftformat python kubernetes-cli fd broot cppcheck openssh macvim loc gopls shfmt rustup minikube ijq kubecolor httpie yt-dlp pipx ruff jj uv kubectl-ai font-inter mise just nbping llmfit shadcn gawk ty fzf weave cloudflare-speed-cli dtop k9s sqlite kustomize pyrefly sem-cli hyperfine hk fnox zizmor herdr binwalk zoxide cmake btop mpv cliclick todoist-cli mac-cleanup-go step certigo cfssl git-filter-repo 1password-cli utiluti usbtree linecast tree-sitter-cli imessage-exporter portop macpow; do
	brew install ${_pkg} || brew upgrade ${_pkg}
done

if [[ -d /Applications/Xcode.app ]]; then
    brew install Nonchalant/appicon/appicon || brew upgade Nonchalant/appicon/appicon
fi

go install github.com/shurcooL/markdownfmt@latest
# Use checksum-verified release binaries to avoid Go checksum database lookup failures.
curl -fsSL https://raw.githubusercontent.com/asheshgoplani/agent-deck/main/install.sh | bash -s -- --non-interactive

for integration in claude codex cursor opencode; do
	herdr integration install "$integration"
done

repair_broken_mise_npm_tools
codex mcp add chrome-devtools -- npx chrome-devtools-mcp@latest || true
claude mcp add chrome-devtools --scope user npx chrome-devtools-mcp@latest || true

(
	cd "${_HERE}"
	mise install
	mise upgrade
)
eval "$(mise activate bash)"
"${_HERE}"/cleanup_mise.sh --apply

curl -fsSL https://bun.com/install | bash

# The installer endpoint can return gzip even without Accept-Encoding.
curl --compressed -fsSL https://antigravity.google/cli/install.sh | bash

python3 - <<'PY'
import json
import os
from pathlib import Path
from stat import S_IMODE
from tempfile import NamedTemporaryFile

settings_path = (Path.home() / ".gemini/antigravity-cli/settings.json").resolve()
try:
    with settings_path.open(encoding="utf-8") as settings_file:
        settings = json.load(settings_file)
        mode = S_IMODE(os.fstat(settings_file.fileno()).st_mode)
except FileNotFoundError:
    settings = {}
    mode = 0o600

if not isinstance(settings, dict):
    raise SystemExit(f"Expected a JSON object in {settings_path}")
if settings.get("modelProvider") != "gemini":
    settings["modelProvider"] = "gemini"
    settings_path.parent.mkdir(parents=True, exist_ok=True)
    temp_file = NamedTemporaryFile(
        mode="w", encoding="utf-8", dir=settings_path.parent, delete=False
    )
    temp_path = Path(temp_file.name)
    try:
        with temp_file:
            json.dump(settings, temp_file, indent=2, ensure_ascii=False)
            temp_file.write("\n")
        temp_path.chmod(mode)
        temp_path.replace(settings_path)
    finally:
        temp_path.unlink(missing_ok=True)
PY

"${_HERE}"/install_claude.sh

for _pipx in token-count llm shot-scraper black ttok git-delete-merged-branches sqlite-utils; do
	pipx install ${_pipx} --force || pipx reinstall ${_pipx}
done
#llm install --upgrade llm-ollama llm-video-frames

#brew cask install java font-hack-nerd-font minikube keybase
brew install --cask gcloud-cli emacs-app || true

"${_HERE}"/update.sh --prefix external

# CMake rebuilds changed sources and reuses up-to-date build outputs.
_WHISPER_DIR="${WHISPER_CPP_DIR:-$HOME/external_src/whisper.cpp}"
if [[ -d "${_WHISPER_DIR}" ]]; then
	cmake -S "${_WHISPER_DIR}" -B "${_WHISPER_DIR}/build"
	cmake --build "${_WHISPER_DIR}/build" --config Release --parallel
fi

"${_HERE}"/update.sh --prefix ${_EMPLOYER} --recurse

if [[ "${_RESOLVE_CLONES}" == true ]]; then
	(cd "${_HERE}" && mise run resolve-clones -- -p "${_EMPLOYER}")
fi

if [[ -f ~/my_src/private/install.sh ]]; then
	~/my_src/private/install.sh
fi

if [[ -f ~/my_src/private/${_EMPLOYER}_install.sh ]]; then
	~/my_src/private/${_EMPLOYER}_install.sh
fi

if [[ -f ~/my_src/private/${_EMPLOYER}_update.sh ]]; then
	~/my_src/private/${_EMPLOYER}_update.sh mac-update
fi

"${_HERE}"/update_rust.sh

gh extension install github/gh-stack

brew outdated
brew outdated --cask

# Let Zsh rebuild its completion cache after the shell and CLI updates.
# A pseudo-terminal also loads interactive plugins when the updater is scheduled.
if ! SHELL_SESSIONS_DISABLE=1 /usr/bin/script -q /dev/null /bin/zsh -lic \
	'(( $+functions[compdef] )) && [[ -s "$ZSH_COMPDUMP" ]]' </dev/null >/dev/null; then
	echo "Could not warm the Zsh completion cache" >&2
fi

set +x

# Show new formulae added to Homebrew in the last week
echo "=== New Homebrew formulae (last week) ==="
_HOMEBREW_CORE_PATH="${HOME}/external_src/homebrew-core"
if [[ -d "${_HOMEBREW_CORE_PATH}" ]]; then
	git -C "${_HOMEBREW_CORE_PATH}" fetch --quiet
	# grep -v exits 1 when there are no new formulae; don't let pipefail + set -e kill the script.
	_NEW_FORMULAE=$(git -C "${_HOMEBREW_CORE_PATH}" log --since="1 week ago" --diff-filter=A --pretty=format: --name-only -- Formula | sort -u | grep -v '^$' || true)
	if [[ -n "${_NEW_FORMULAE}" ]]; then
		echo "${_NEW_FORMULAE}" | while read -r formula_path; do
			formula_name=$(basename "${formula_path}" .rb)
			desc=$(brew info "${formula_name}" 2>/dev/null | sed -n '2p')
			printf "%-30s %s\n" "${formula_name}" "${desc}"
		done
	else
		echo "No new formulae this week"
	fi
else
	echo "homebrew-core not found at ${_HOMEBREW_CORE_PATH}"
fi

echo "=== ${_EMPLOYER} wedged clone summary ==="
_WEDGED_CLONES=$(list_wedged_employer_clones)
if [[ -n "${_WEDGED_CLONES}" ]]; then
	echo "${_WEDGED_CLONES}" | while IFS=$'\t' read -r clone_name reason; do
		printf "%-24s %s\n" "${clone_name}" "${reason}"
	done
	echo
	echo "Run: mise run resolve-clones -- -p ${_EMPLOYER}"
else
	echo "No wedged ${_EMPLOYER} clones found."
fi

grep agent ~/.zshrc || true
