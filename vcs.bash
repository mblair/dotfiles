#!/usr/bin/env bash

pretty_date() {
	_TS=$1
	_FORMAT='+%Y%m%dT%H%M'

	if [[ $(uname -s) == 'Darwin' ]]; then
		date -u -j -f '%s' "${_TS}" "${_FORMAT}"
	else
		date -u --date @"${_TS}" "${_FORMAT}"
	fi
}

git_revid() {
	git log -n1 --format='%H'
}

git_epoch() {
	git log -n1 --format='%at'
}

git_branch() {
	git symbolic-ref --short -q HEAD
}

git_clean() {
	git clean -fdx
	git reset --hard
}

git_is_dirty() {
	[[ -n "$(git status --porcelain=v1 --untracked-files=normal)" ]]
}

# Empty output means there is no interrupted operation. Git can point
# linked worktrees at an absolute gitdir outside the checkout.
git_operation_reason() {
	local dir=${1:-.} gitdir unmerged
	gitdir=$(git -C "$dir" rev-parse --absolute-git-dir) || return 1
	if [[ -d $gitdir/rebase-merge || -d $gitdir/rebase-apply ]]; then
		echo rebase
	elif [[ -f $gitdir/MERGE_HEAD ]]; then
		echo merge
	elif [[ -f $gitdir/CHERRY_PICK_HEAD ]]; then
		echo cherry-pick
	elif [[ -f $gitdir/REVERT_HEAD ]]; then
		echo revert
	elif [[ -f $gitdir/BISECT_LOG ]]; then
		echo bisect
	else
		unmerged=$(git -C "$dir" ls-files --unmerged) || return 1
		if [[ -n $unmerged ]]; then
			echo "unmerged paths"
		fi
	fi
}

git_is_linked_worktree() {
	local dir=${1:-.} worktree common
	worktree=$(git -C "$dir" rev-parse --absolute-git-dir) || return 1
	common=$(git -C "$dir" rev-parse --path-format=absolute --git-common-dir) || return 1
	[[ $worktree != "$common" ]]
}

run_with_optional_timeout() {
	local _timeout_seconds=$1
	shift

	if command -v timeout &>/dev/null; then
		timeout "${_timeout_seconds}" "$@"
	elif command -v gtimeout &>/dev/null; then
		gtimeout "${_timeout_seconds}" "$@"
	else
		"$@"
	fi
}

git_default_branch_for_remote() {
	local remote=$1 ref
	if ref=$(git symbolic-ref --quiet --short "refs/remotes/$remote/HEAD" 2>/dev/null); then
		echo "${ref#"$remote"/}"
		return 0
	fi
	# Use the ref directly instead of parsing human-readable, localized output.
	ref=$(GIT_TERMINAL_PROMPT=0 git ls-remote --symref "$remote" HEAD |
		awk '$1 == "ref:" && $3 == "HEAD" { sub(/^refs\/heads\//, "", $2); print $2 }') || return 1
	if [[ -z $ref ]]; then
		echo "Unable to determine default branch for $remote" >&2
		return 1
	fi
	echo "$ref"
}

git_update() {
	local _current_branch _remote _git_dir _repo_reflog _default_branch reason
	_current_branch=$(git branch --show-current) || return 1
	reason=$(git_operation_reason) || return 1
	if [[ -n $reason ]]; then
		echo "Skipping repo with $reason"
		[[ $reason == "unmerged paths" ]] && return 11
		return 10
	fi

	if git_is_dirty; then
		echo "Skipping dirty repo"
		return 12
	fi

	# Try origin first, fall back to upstream if origin is unreachable
	_remote="origin"
	if ! run_with_optional_timeout 5 git ls-remote --exit-code origin &>/dev/null; then
		if git remote get-url upstream &>/dev/null; then
			echo "origin unreachable, using upstream instead"
			_remote="upstream"
		else
			echo "origin unreachable and no upstream remote, skipping"
			return 20
		fi
	fi

	# Stale reflog for ${_remote}/<repo-dir> can break fetch; remove before pull.
	_git_dir=$(git rev-parse --git-dir)
	_repo_reflog="${_git_dir}/logs/refs/remotes/${_remote}/$(basename "$(git rev-parse --show-toplevel)")"
	if [[ -f "${_repo_reflog}" ]]; then
		rm -f -- "${_repo_reflog}"
	fi

	git fetch --prune "${_remote}" || return 21
	_default_branch=$(git_default_branch_for_remote "${_remote}") || return 22
	git checkout "${_default_branch}" || return 23
	git branch --set-upstream-to="${_remote}"/"${_default_branch}" "${_default_branch}"

	if [[ -f .gitmodules ]]; then
		git submodule update --init || return 24
	fi
	git merge --ff-only "${_remote}"/"${_default_branch}" || return 25
	if [[ -n "${_current_branch}" && $_default_branch != "$_current_branch" ]]; then
		git checkout "${_current_branch}" || return 26
	fi

	#git-delete-merged-branches
}

# A single caller can accept the same nonfatal skips as the batch updater.
git_update_one() (
	local dir=$1 label=${2:-$1} rc
	cd "$dir" || return 1
	if git_is_linked_worktree; then
		echo "Skipping linked git worktree: $dir"
		return 0
	fi
	echo "$dir"
	if git_update; then
		return 0
	else
		rc=$?
	fi
	case $rc in
	10 | 11 | 12) return 0 ;;
	*)
		echo "Failed to update $label: git_update exited $rc" >&2
		return "$rc"
		;;
	esac
)

# Current-branch updates for server checkouts. Never switch branches here.
git_update_ff_only() {
	git -C "$1" pull --ff-only --prune
}

git_pull_with_stash() (
	local dir=$1 arg reason before after status=0 ff_only=false
	local -a stash=(push)
	shift
	for arg in "$@"; do
		case $arg in
		--include-untracked) stash+=("$arg") ;;
		--ff-only) ff_only=true ;;
		*)
			echo "Unknown stash/pull option: $arg" >&2; return 2
			;;
		esac
	done
	cd "$dir" || return 1
	reason=$(git_operation_reason) || return 1
	if [[ -n $reason ]]; then
		echo "Cannot update $dir during $reason" >&2
		return 1
	fi

	# Preserve a pre-existing stash and staged changes, even if pull fails.
	before=$(git rev-parse -q --verify refs/stash || true)
	git stash "${stash[@]}" -m "update: $dir" || return 1
	after=$(git rev-parse -q --verify refs/stash || true)
	if [[ $ff_only == true ]]; then
		git_update_ff_only . || status=$?
	else
		git pull || status=$?
	fi
	if [[ $after != "$before" ]]; then
		reason=$(git_operation_reason) || return 1
		if [[ -n $reason ]] || ! git stash apply --index "$after"; then
			echo "Could not restore changes in $dir. Stash $after retained." >&2
			return 1
		fi
		# Never pop a stash that arrived while the pull was running.
		if [[ $(git rev-parse -q --verify refs/stash) == "$after" ]]; then
			git stash drop --quiet || return 1
		fi
	fi
	return "$status"
)

# Clone when missing. For an existing checkout validate its origin before
# applying the caller's update policy. The same GitHub URL can omit .git.
git_ensure_repo() {
	local url=$1 dir=$2 policy=${3:-ff-only} origin
	# Git resolves configured relative filesystem remotes from the checkout.
	# Resolve a relative clone source from the caller's directory instead.
	case $url in
	/* | *:*) ;;
	*) url=$(cd "$url" && pwd -P) || return 1 ;;
	esac
	if [[ ! -e $dir && ! -L $dir ]]; then
		mkdir -p "$(dirname "$dir")" || return 1
		git clone -- "$url" "$dir"
		return
	fi
	if [[ ! -e $dir/.git ]] || ! origin=$(git -C "$dir" config --local --get remote.origin.url); then
		echo "No Git checkout with an origin at $dir" >&2
		return 1
	fi
	case $origin in
	/* | *:*) ;;
	*) origin=$(cd "$dir" && cd "$origin" && pwd -P) || return 1 ;;
	esac
	case $url in
	https://github.com/* | git@github.com:*)
		url=${url%.git}
		origin=${origin%.git}
		;;
	esac
	if [[ $origin != "$url" ]]; then
		echo "Unexpected origin in $dir" >&2
		return 1
	fi

	case $policy in
	ff-only) git_update_ff_only "$dir" ;;
	rebase) git -C "$dir" pull --rebase --autostash ;;
	stash) git_pull_with_stash "$dir" ;;
	stash-untracked) git_pull_with_stash "$dir" --include-untracked ;;
	update) git_update_one "$dir" ;;
	*)
		echo "Unknown update policy: $policy" >&2; return 2
		;;
	esac
}

git_ensure_oh_my_zsh() {
	local dir=$1 url=https://github.com/ohmyzsh/ohmyzsh.git origin
	if [[ -e $dir/.git ]]; then
		origin=$(git -C "$dir" config --local --get remote.origin.url) || return 1
		if [[ ${origin%.git} == https://github.com/robbyrussell/oh-my-zsh ]]; then
			url=$origin
		fi
	fi
	git_ensure_repo "$url" "$dir" ff-only
}
