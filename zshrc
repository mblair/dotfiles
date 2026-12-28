_EMPLOYER="descript"

if [[ $OSTYPE == darwin* ]]; then
	_EMACS=/opt/homebrew/bin/emacs
	_EMACS_C="${_EMACS}client"
	#_EMACS="/Applications/Emacs.app/Contents/MacOS/Emacs --daemon"
	#_EMACS_C="/Applications/Emacs.app/Contents/MacOS/bin/emacsclient"
else
	_EMACS=/usr/bin/emacs
	_EMACS_C="${_EMACS}client"
fi

ZSH=$HOME/.oh-my-zsh
ZSH_THEME="robbyrussell"
DISABLE_CORRECTION=true
DISABLE_UPDATE_PROMPT=true
DISABLE_AUTO_UPDATE=true

plugins=(git golang python gcloud brew gh kubectl terraform rust)
if [[ $OSTYPE == darwin* ]]; then
	plugins+=(macos)
	# OrbStack adds this in .zprofile. Keep the same completion cache in non-login shells.
	if [[ -d "$HOME/.orbstack/shell/completions/zsh" ]] && (( ! ${fpath[(Ie)$HOME/.orbstack/shell/completions/zsh]} )); then
		fpath+=("$HOME/.orbstack/shell/completions/zsh")
	fi
fi

source $ZSH/oh-my-zsh.sh

alias es="${_EMACS} --daemon"
alias ek="${_EMACS_C} --eval \"(progn (setq kill-emacs-hook 'nil) (kill-emacs))\""
alias ekk="pkill -9 -f '[e]macs'"
#alias eclean="rm -rf ~/.emacs.d; mkdir -p ~/.emacs.d; ln -s ~/my_src/dotfiles/init.el ~/.emacs.d/init.el"
#alias eclean="rm -r ~/.emacs.d; (cd ~/external_src/prelude && git clean -fdx && git pull); ln -s ~/external_src/prelude ~/.emacs.d; cp ~/external_src/prelude/sample/prelude-modules.el ~/.emacs.d/; echo \"(require 'prelude-helm)\" >> ~/.emacs.d/prelude-modules.el; echo \"(require 'prelude-helm-everywhere)\" >> ~/.emacs.d/prelude-modules.el; echo \"(require 'prelude-go)\" >> ~/.emacs.d/prelude-modules.el; echo \"(require 'prelude-clojure)\" >> ~/.emacs.d/prelude-modules.el; ln -s ~/my_src/dotfiles/prelude/personal.el ~/.emacs.d/personal"
alias eclean="rm -r ~/.emacs.d; (cd ~/external_src/prelude && git clean -fdx && git pull); ln -s ~/external_src/prelude ~/.emacs.d; ln -s ~/my_src/dotfiles/prelude/personal.el ~/.emacs.d/personal"

if [[ $OSTYPE == darwin* ]]; then
	export VISUAL="${_EMACS_C} -c -n"
	alias E="${_EMACS_C} -c -n"
	alias e="${_EMACS_C} -ct"

	export GIT_EDITOR='vim -f'
	export EDITOR='vim -f'
	export HOMEBREW_EDITOR='vim -f'
	export HOMEBREW_NO_ASK=1

	# http://tug.org/mactex/faq/
	if [[ -d "/usr/texbin" ]]; then
		export PATH="/usr/texbin:$PATH"
	fi

	export PATH="$PATH:$HOME/go/bin"

	# So we can find Homebrew.
	#export PATH="/usr/local/bin:$PATH"
	export HF_HUB_ENABLE_HF_TRANSFER=True

	if [[ -f "/Users/matt/venv/bin/activate" ]]; then
		source /Users/matt/venv/bin/activate
		export PATH="/Users/matt/venv/bin:$PATH"
	fi

	if [[ -d "$HOME/.cabal/bin" ]]; then
		export PATH="$HOME/.cabal/bin:$PATH"
	fi

	if which zoxide >/dev/null; then
		eval "$(zoxide init zsh --cmd j)"
	fi

	#export JAVA_HOME="$(/usr/libexec/java_home)"
	#alias jdk8="export JAVA_HOME=$(/usr/libexec/java_home -v 1.8)"

	if which rbenv >/dev/null; then
		eval "$(rbenv init -)"
	fi

	#if which node >/dev/null; then
	#	_NODE_VERSION=$(node --version | tr -d 'A-Za-z')
	#	export PATH="/usr/local/Cellar/node/${_NODE_VERSION}/bin:$PATH"
	#fi

	if [[ -n "${HOMEBREW_PREFIX:-}" && -d "$HOMEBREW_PREFIX/opt/python/libexec/bin" ]]; then
		export PATH="$HOMEBREW_PREFIX/opt/python/libexec/bin:$PATH"
	fi

	alias ag='rg --hidden'
	alias rg='rg --hidden'
	alias remove-whitespace="gsed -i 's/[ \t]*$//'"
elif [[ $OSTYPE == linux* ]]; then
	alias E="${_EMACS_C} -ct"
	if [[ -d ~/go/bin ]]; then
		PATH="~/go/bin/:$PATH"
	fi

	if dpkg -l | grep --silent autojump; then
		. /usr/share/autojump/autojump.sh
	fi
fi

alias b="brew"
alias m="mise"
alias c="clear"
alias dc="cd"
alias f="fd -H"
alias l="ls -lha"
alias p="ping google.com"
alias pw="prettier --write --print-width=110"
alias update-packages="make -f ~/Dropbox/experiments/Makefile update-packages"
alias cifmt='find . -type f -name "ci.sh" | xargs -I__ shfmt -i 2 -w __'
alias rscp='rsync -aP --no-whole-file --inplace'
alias rsmv='rscp --remove-source-files'
alias myip="curl -s https://api.ipify.org\?format\=json | jq -r '.ip'"
alias wattage="system_profiler SPPowerDataType | awk '/Wattage/ {print \$3}'"
alias battery="pmset -g batt | grep -o '[0-9]*%'"
alias ocd="open -a /Applications/OpenCode.app"

if [[ -f ~/my_src/private/${_EMPLOYER}_rc ]]; then
	. ~/my_src/private/${_EMPLOYER}_rc
fi

if [[ -f ~/my_src/private/matt_rc ]]; then
	. ~/my_src/private/matt_rc
fi

cleanup() {
	ls | while read -r FILE; do
		mv -v "$FILE" $(echo $FILE | tr ' ' '_' | tr -d '[{}(),\!]:"' | tr -d "\'" | tr '[A-Z]' '[a-z]' | tr '&' 'n' | sed 's/_-_/_/g')
	done
}

alias yt='youtube-dl -o "%(title)s-%(id)s.%(ext)s" --no-mtime'
alias yta='youtube-dl -o "%(title)s-%(id)s.%(ext)s" --extract-audio --no-mtime'

alias cca='ccat -C=always'

#from @ryankaplan
#-r 10 reduces frame rate from 25 to 10
#-s 600 x 400 tells max width and height
#--delay=3 means 30ms between each gif
#--optimize=3 says use slowest optimization for best file size
gif() {
	if (( $# < 1 )); then
		print -u2 'usage: gif INPUT [OUTPUT]'
		return 2
	fi

	local output="${2:-${1:r}.gif}"
	ffmpeg -i "$1" -pix_fmt rgb24 -r 20 -f gif - | gifsicle --optimize=3 --delay=3 >"$output"
}

d-ytdlp() {
	emulate -L zsh
	set -o pipefail

	local format_selector="bv*[ext=mp4][vcodec^=avc1]+ba*[ext=m4a]/b[ext=mp4][vcodec^=avc1]"
	local -a ytdlp_args
	ytdlp_args=(-f "$format_selector" --merge-output-format mp4 "$@")

	if command -v jq >/dev/null 2>&1; then
		command yt-dlp --simulate --dump-single-json --no-warnings "${ytdlp_args[@]}" | jq -r '
			def size:
				(.filesize // .filesize_approx) as $bytes
				| if $bytes then "\((($bytes / 1048576 * 10) | round) / 10)MiB" else "unknown size" end;
			def fps:
				if .fps then " \(.fps)fps" else "" end;
			def fmt_line:
				"  \(.format_id): \(.ext // "?") \((.resolution // .format_note // "unknown"))\(fps), video=\(.vcodec // "none"), audio=\(.acodec // "none"), \(size)";
			def selected:
				"d-ytdlp: \(.title // .id // "video") -> \(.format_id // "unknown")",
				(if (.requested_formats // []) != [] then (.requested_formats[] | fmt_line) else fmt_line end);
			if ._type == "playlist" and (.entries // null) then
				.entries[]? | select(. != null) | selected
			else
				selected
			end
		' >&2 || return 1
	else
		command yt-dlp --simulate --no-warnings "${ytdlp_args[@]}" --print 'd-ytdlp: %(title)s -> %(format_id)s: %(ext)s %(resolution)s, video=%(vcodec)s, audio=%(acodec)s' >&2 || return 1
	fi

	command yt-dlp "${ytdlp_args[@]}"
}

_yt_transcribe_setup() {
	emulate -L zsh

	local cmd="${1:-yt-transcribe}"
	local whisper_dir="${WHISPER_CPP_DIR:-$HOME/external_src/whisper.cpp}"
	local whisper_cli="${WHISPER_CPP_BIN:-$whisper_dir/build/bin/whisper-cli}"
	local whisper_lang="${WHISPER_CPP_LANG:-en}"
	local whisper_model_name="${WHISPER_CPP_MODEL_NAME:-base.en}"
	local default_model="$whisper_dir/models/ggml-$whisper_model_name.bin"
	local whisper_model="${WHISPER_CPP_MODEL:-$default_model}"

	if ! command -v ffmpeg >/dev/null 2>&1; then
		echo "$cmd: ffmpeg not found" >&2
		return 1
	fi
	if [[ ! -d "$whisper_dir" ]]; then
		echo "$cmd: whisper.cpp not found at $whisper_dir" >&2
		return 1
	fi
	if [[ ! -x "$whisper_cli" ]]; then
		if ! command -v cmake >/dev/null 2>&1; then
			echo "$cmd: cmake not found; cannot build whisper.cpp" >&2
			return 1
		fi
		echo "$cmd: building whisper.cpp" >&2
		(
			cd "$whisper_dir" &&
				cmake -B build &&
				cmake --build build --config Release
		) || return 1
	fi
	if [[ ! -f "$whisper_model" ]]; then
		if [[ "$whisper_model" != "$default_model" ]]; then
			echo "$cmd: whisper model not found at $whisper_model" >&2
			return 1
		fi
		echo "$cmd: downloading whisper.cpp model $whisper_model_name" >&2
		(
			cd "$whisper_dir" &&
				bash ./models/download-ggml-model.sh "$whisper_model_name"
		) || return 1
	fi

	typeset -g _YT_TRANSCRIBE_WHISPER_CLI="$whisper_cli"
	typeset -g _YT_TRANSCRIBE_WHISPER_MODEL="$whisper_model"
	typeset -g _YT_TRANSCRIBE_WHISPER_LANG="$whisper_lang"
}

_yt_transcribe_file() (
	emulate -L zsh
	set -o pipefail

	local cmd="$1"
	local media_path="${2:A}"
	local out_dir="${3:-${media_path:h}}"
	local out_base="$out_dir/${${media_path:t}%.*}"
	local tmpdir
	# Publish only complete transcripts; keep staging on the destination filesystem.
	tmpdir="$(mktemp -d "$out_dir/.yt-transcribe.XXXXXX")" || return 1
	trap 'rm -rf -- "$tmpdir"' EXIT
	trap 'exit 130' INT
	trap 'exit 143' TERM

	echo "$cmd: converting $media_path to wav" >&2
	ffmpeg -nostdin -hide_banner -loglevel error -y -i "$media_path" \
		-ar 16000 -ac 1 -c:a pcm_s16le "$tmpdir/audio.wav" </dev/null || return 1

	echo "$cmd: transcribing $media_path with whisper.cpp" >&2
	"$_YT_TRANSCRIBE_WHISPER_CLI" -m "$_YT_TRANSCRIBE_WHISPER_MODEL" \
		-l "$_YT_TRANSCRIBE_WHISPER_LANG" -f "$tmpdir/audio.wav" \
		-otxt -of "$tmpdir/transcript" -np </dev/null >/dev/null || return 1
	[[ -s "$tmpdir/transcript.txt" ]] || return 1
	mv -f -- "$tmpdir/transcript.txt" "$out_base.txt" || return 1

	print -r -- "$out_base.txt"
)

yt-transcribe-local() (
	emulate -L zsh
	set -o pipefail

	if [[ $# -eq 0 ]]; then
		set -- .
	fi

	_yt_transcribe_setup yt-transcribe-local || return 1

	local target media_path
	for target in "$@"; do
		if [[ -d "$target" ]]; then
			local found=0
			for media_path in "$target"/*.(mp4|mkv|webm|m4a|mp3|wav|opus|flac|mov)(N); do
				found=1
				_yt_transcribe_file yt-transcribe-local "$media_path" || return 1
			done
			if [[ "$found" -eq 0 ]]; then
				echo "yt-transcribe-local: no supported media files found in $target" >&2
			fi
		elif [[ -f "$target" ]]; then
			_yt_transcribe_file yt-transcribe-local "$target" || return 1
		else
			echo "yt-transcribe-local: not a file or directory: $target" >&2
			return 1
		fi
	done
)

# Download YouTube videos/playlists as WebM/MKV + local Whisper .txt transcripts.
# Usage: yt-download-transcribe URL [DIRECTORY] (defaults to the current directory).
# Reruns find videos by ID, resume partial downloads, and fill in missing transcripts.
yt-download-transcribe() (
	emulate -L zsh
	set -o pipefail

	if [[ $# -eq 1 && ( "$1" == --help || "$1" == -h ) ]]; then
		print 'Usage: yt-download-transcribe URL [DIRECTORY]'
		print 'Download a YouTube video or playlist plus .txt transcripts; skip completed files.'
		return 0
	fi
	if (( $# < 1 || $# > 2 )) || [[ -z "$1" ]]; then
		print -u2 'Usage: yt-download-transcribe URL [DIRECTORY]'
		return 2
	fi
	if ! command -v yt-dlp >/dev/null 2>&1; then
		print -u2 'yt-download-transcribe: yt-dlp not found'
		return 1
	fi
	_yt_transcribe_setup yt-download-transcribe || return 1

	local url="$1" out_dir="${2:-.}" tmpdir
	mkdir -p -- "$out_dir" || return 1
	out_dir="${out_dir:A}"
	tmpdir="$(mktemp -d "${TMPDIR:-/tmp}/yt-download-transcribe.XXXXXX")" || return 1
	trap 'rm -rf -- "$tmpdir"' EXIT
	trap 'exit 130' INT
	trap 'exit 143' TERM

	command yt-dlp --ignore-config --yes-playlist --flat-playlist \
		--print '%(id)s' -- "$url" > "$tmpdir/ids" || return 1
	if [[ ! -s "$tmpdir/ids" ]]; then
		print -u2 'yt-download-transcribe: no videos found'
		return 1
	fi

	local video_id media_path txt_path
	local -a media_files
	local -A seen_ids
	local completed=0 skipped=0 failed=0
	while IFS= read -r video_id; do
		if [[ ! "$video_id" =~ '^[A-Za-z0-9_-]{11}$' ]]; then
			print -u2 -- "yt-download-transcribe: invalid YouTube video ID: $video_id"
			(( failed += 1 ))
			continue
		fi
		[[ -n "${seen_ids[$video_id]}" ]] && continue
		seen_ids[$video_id]=1
		media_files=( "$out_dir"/*"[$video_id]".(webm|mkv|mp4)(N) )
		if (( ${#media_files} == 0 )); then
			if ! command yt-dlp --ignore-config --no-playlist --no-overwrites --continue \
				--merge-output-format 'webm/mkv' --concurrent-fragments 4 \
				--sleep-requests 0.75 --sleep-interval 2 --max-sleep-interval 5 \
				-P "$out_dir" -o '%(title)s [%(id)s].%(ext)s' \
				-- "https://www.youtube.com/watch?v=$video_id" </dev/null; then
				(( failed += 1 ))
				continue
			fi
			media_files=( "$out_dir"/*"[$video_id]".(webm|mkv|mp4)(N) )
		fi
		if (( ${#media_files} != 1 )) || [[ ! -s "${media_files[1]}" ]]; then
			print -u2 -- "yt-download-transcribe: expected one nonempty video for $video_id; found ${#media_files}"
			(( failed += 1 ))
			continue
		fi
		media_path="${media_files[1]}"
		txt_path="${media_path:r}.txt"
		if [[ -s "$txt_path" ]]; then
			print -- "yt-download-transcribe: already complete: ${media_path:t}"
			(( skipped += 1 ))
			continue
		fi

		if _yt_transcribe_file yt-download-transcribe "$media_path" >/dev/null; then
			print -- "yt-download-transcribe: complete: $txt_path"
			(( completed += 1 ))
		else
			print -u2 -- "yt-download-transcribe: transcription failed: $media_path"
			(( failed += 1 ))
		fi
	done < "$tmpdir/ids"

	print -- "yt-download-transcribe: $completed completed, $skipped already complete, $failed failed"
	(( failed == 0 ))
)

# Transcribe an audio/video file with whisper.cpp -> [basename].txt beside the file.
# Usage: audio-transcribe recording.m4a
audio-transcribe() (
	emulate -L zsh

	local media_path="$1"
	if (( $# != 1 )) || [[ -z "$media_path" ]]; then
		echo "Usage: audio-transcribe FILE" >&2
		return 1
	fi
	if [[ ! -f "$media_path" ]]; then
		echo "audio-transcribe: not a file: $media_path" >&2
		return 1
	fi

	yt-transcribe-local "$media_path"
)

yt-transcribe() (
	emulate -L zsh
	set -o pipefail

	local url="$1"
	if [[ -z "$url" ]]; then
		echo "Usage: yt-transcribe URL" >&2
		return 1
	fi

	if ! command -v yt-dlp >/dev/null 2>&1; then
		echo "yt-transcribe: yt-dlp not found" >&2
		return 1
	fi
	_yt_transcribe_setup yt-transcribe || return 1

	local tmpdir
	tmpdir="$(mktemp -d "${TMPDIR:-/tmp}/yt-transcribe.XXXXXX")" || return 1
	trap 'rm -rf "$tmpdir"' EXIT

	echo "yt-transcribe: downloading audio" >&2
	local audio_path
	audio_path="$(yt-dlp --quiet --no-warnings --no-playlist \
		-f "bestaudio/best" \
		-o "$tmpdir/%(title).180B [%(id)s].%(ext)s" \
		--print after_move:filepath \
		"$url")" || return 1
	audio_path="${audio_path##*$'\n'}"

	_yt_transcribe_file yt-transcribe "$audio_path" "${PWD:A}" || return 1
)

av1tohevc() {
	local in="$1"
	if [[ -z "$in" ]]; then
		echo "Usage: av1tohevc /path/to/file.mp4"
		return 1
	fi
	local out="${in%.mp4}-HEVC.mp4"
	ffmpeg -i "$in" \
		-c:v libx265 -preset slow -crf 20 -pix_fmt yuv420p -tag:v hvc1 -movflags +faststart \
		-c:a aac -b:a 192k \
		"$out"
}

if [[ -d $HOME/.cargo/bin ]]; then
	# Prefer rustup over Homebrew. The later mise activation keeps project overrides first.
	path=("$HOME/.cargo/bin" "${(@)path:#$HOME/.cargo/bin}")
fi

if [[ -d $HOME/.go/bin ]]; then
	export PATH=$PATH:$HOME/.go/bin
fi

ff() {
	ffmpeg -i "$1" -b:a 320k "${1%.*}".mp3
}

gif2png() {
	convert -verbose -coalesce "$1" "${1%.*}".png
}

npmu() {
	npm ls -depth 0 --json | jq ".dependencies | keys" | jq -r '@sh' | tr -d "'" | tr " " "\n" | xargs -I__ npm i --save __@latest
}

if command -v mise >/dev/null; then
	eval "$(command mise activate zsh --shims)"
fi

if command -v twig >/dev/null 2>&1; then
	_twig_load() {
		local shell_init wrapper=$functions[twig]
		shell_init=$(command twig shell-init zsh) || return
		eval "$shell_init" || return
		# Only dispatch if shell-init replaced our wrapper.
		[[ $functions[twig] != "$wrapper" ]]
	}

	twig() {
		_twig_load && twig "$@"
	}

	_twig_lazy_complete() {
		_twig_load && _twig_complete "$@"
	}
	compdef _twig_lazy_complete twig
fi

# Added by LM Studio CLI (lms)
export PATH="$PATH:/Users/matt/.lmstudio/bin"
# End of LM Studio CLI section

# bun completions
[ -s "/Users/matt/.bun/_bun" ] && source "/Users/matt/.bun/_bun"

# bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"

if [[ -d "$HOME/.local/bin" ]]; then
	case ":$PATH:" in
	*":$HOME/.local/bin:"*) ;;
	*) export PATH="$HOME/.local/bin:$PATH" ;;
	esac
fi

code_locs() {
	scc "${1:-.}" --by-file -s code --exclude-dir .git,node_modules,dist,build,coverage,vendor,tmp,out,target,.next,.turbo --no-min-gen --no-large
}

_fzf_shell="${HOMEBREW_PREFIX:-}/opt/fzf/shell"
if [[ -n "${HOMEBREW_PREFIX:-}" && -r "$_fzf_shell/key-bindings.zsh" && -r "$_fzf_shell/completion.zsh" ]]; then
	source "$_fzf_shell/key-bindings.zsh"
	source "$_fzf_shell/completion.zsh"
elif command -v fzf >/dev/null; then
	source <(fzf --zsh)
fi
unset _fzf_shell

alias isodate='date -u +"%Y-%m-%dT%H:%M:%SZ"'
alias tz='date +"%z"'

# Added by Antigravity CLI installer
export PATH="/Users/matt/.local/bin:$PATH"

# Added by Antigravity CLI installer
export PATH="/Users/matthew/.local/bin:$PATH"

# Make 4K Descript copies of widescreen GoPro clips.
gopro4k() {
  emulate -L zsh
  (( $# )) || { print -u2 'Usage: gopro4k clip.MP4 [more clips ...]'; return 2; }
  local src dst temp
  local -i failed=0
  for src in "$@"; do
    src=${src:a}
    [[ -f $src ]] || { print -u2 -r "Missing file: $src"; failed=1; continue; }
    dst="${src:r}_4K.mp4"
    [[ ! -e $dst ]] || { print -r "Skipping existing file: $dst"; continue; }
    temp=$(mktemp -d "${src:h}/.gopro4k.XXXXXXXX") || return 1
    {
      if command ffmpeg -hide_banner -loglevel warning -stats -nostdin -n -i "$src" \
        -map 0:v:0 -map '0:a?' -vf 'scale=3840:2160:flags=lanczos' \
        -c:v libx264 -pix_fmt yuv420p -preset fast -crf 18 -c:a copy \
        -movflags +faststart "$temp/output.mp4" &&
        command mv -n "$temp/output.mp4" "$dst" && [[ ! -e $temp/output.mp4 ]]; then
        print -r "Created $dst"
      else
        print -u2 -r "Conversion failed: $src"
        failed=1
      fi
    } always {
      [[ -f $temp/output.mp4 ]] && command unlink "$temp/output.mp4"
      command rmdir "$temp"
    }
  done
  return $failed
}
