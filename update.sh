#!/usr/bin/env bash

set -xueo pipefail

_HERE=$(
	cd "$(dirname "$0")"
	pwd
)

# shellcheck source=./vcs.bash
source "${_HERE}/vcs.bash"

PREFIX=""
RECURSE=false
RECOVER_DIRTY=false
LAST_PATH_IS_GIT_REPO=false
UPDATED_REPOS=()
SKIPPED_WORKTREE_REPOS=()
SKIPPED_IN_PROGRESS_REPOS=()
SKIPPED_UNMERGED_REPOS=()
SKIPPED_DIRTY_REPOS=()
FAILED_REPOS=()

usage() {
	echo "Usage: $0 --prefix <prefix> [--recurse|--recursive] [--recover-dirty]"
	echo "  -p, --prefix <prefix>    Repo prefix under ~/<prefix>_src"
	echo "  -r, --recurse            Recurse into nested directories when a top-level entry is not a git repo"
	echo "      --recursive          Alias for --recurse"
	echo "      --recover-dirty      Ask the optional repository hook to recover skipped dirty clones"
	echo "  DOTFILES_UPDATE_HOOK     Absolute path to a Bash script supporting before-repo and recover-dirty"
}

is_git_repo() {
	git rev-parse --is-inside-work-tree &>/dev/null
}

update_repo_path() {
	_repo_path=$1
	LAST_PATH_IS_GIT_REPO=false

	echo "${_repo_path}"
	cd "${_repo_path}"
	if is_git_repo; then
		LAST_PATH_IS_GIT_REPO=true
		# Linked worktrees share refs with their main clone. Leave their branches
		# and files alone, and keep LAST_PATH_IS_GIT_REPO true to prevent recursion.
		if git_is_linked_worktree; then
			echo "Skipping linked git worktree: ${_repo_path}"
			SKIPPED_WORKTREE_REPOS+=("${_repo_path}")
			return 0
		fi
		if [[ -n ${DOTFILES_UPDATE_HOOK:-} ]]; then
			bash "$DOTFILES_UPDATE_HOOK" before-repo "$PREFIX"
		fi
		if git_update; then
			record_git_update_result "${_repo_path}" 0
		else
			record_git_update_result "${_repo_path}" $?
		fi
	else
		echo "Skipping non-git directory: ${_repo_path}"
	fi
}

record_git_update_result() {
	_repo_path=$1
	_status=$2

	case "${_status}" in
	0)
		UPDATED_REPOS+=("${_repo_path}")
		;;
	10)
		SKIPPED_IN_PROGRESS_REPOS+=("${_repo_path}")
		;;
	11)
		SKIPPED_UNMERGED_REPOS+=("${_repo_path}")
		;;
	12)
		SKIPPED_DIRTY_REPOS+=("${_repo_path}")
		;;
	*)
		FAILED_REPOS+=("${_repo_path} (exit ${_status})")
		;;
	esac
}

print_repo_group() {
	_label=$1
	shift
	_repos=("$@")

	echo "${_label}: ${#_repos[@]}"
	for _repo in ${_repos[@]+"${_repos[@]}"}; do
		echo "  ${_repo}"
	done
}

while [ "$#" -gt 0 ]; do
	case "$1" in
	-p | --prefix)
		PREFIX="$2"
		shift 2
		;;
	--prefix=*)
		PREFIX="$(echo "$1" | cut -c"10-")"
		shift
		;;
	-r | --recurse | --recursive)
		RECURSE=true
		shift
		;;
	--recover-dirty)
		RECOVER_DIRTY=true
		shift
		;;
	-h | --help)
		usage
		exit 0
		;;
	*)
		echo "Unknown argument: $1" >&2
		usage >&2
		exit 1
		;;
	esac
done

if [[ -z "${PREFIX}" ]]; then
	echo "--prefix is required" >&2
	usage >&2
	exit 1
fi

if [[ -n ${DOTFILES_UPDATE_HOOK:-} && ($DOTFILES_UPDATE_HOOK != /* || ! -f $DOTFILES_UPDATE_HOOK) ]]; then
	echo "DOTFILES_UPDATE_HOOK must point to an existing absolute path" >&2
	exit 30
fi
if [[ $RECOVER_DIRTY == true && -z ${DOTFILES_UPDATE_HOOK:-} ]]; then
	echo "--recover-dirty requires DOTFILES_UPDATE_HOOK" >&2
	exit 30
fi

_outer_dir=~/"$PREFIX"_src

if [[ -d ${_outer_dir} ]]; then
	cd "${_outer_dir}"
	for _inner_path in "${_outer_dir}"/*; do
		if [[ -d "${_inner_path}" ]]; then
			update_repo_path "${_inner_path}"
			if [[ "${RECURSE}" == true && "${LAST_PATH_IS_GIT_REPO}" != true ]]; then
				for _nested_path in "${_inner_path}"/*; do
					if [[ -d "${_nested_path}" ]]; then
						update_repo_path "${_nested_path}"
					fi
				done
			fi
		fi
	done
fi

echo "=== update.sh summary for ${PREFIX} ==="
print_repo_group "updated" ${UPDATED_REPOS[@]+"${UPDATED_REPOS[@]}"}
print_repo_group "skipped (linked worktree)" ${SKIPPED_WORKTREE_REPOS[@]+"${SKIPPED_WORKTREE_REPOS[@]}"}
print_repo_group "skipped (in-progress git op)" ${SKIPPED_IN_PROGRESS_REPOS[@]+"${SKIPPED_IN_PROGRESS_REPOS[@]}"}
print_repo_group "skipped (unmerged paths)" ${SKIPPED_UNMERGED_REPOS[@]+"${SKIPPED_UNMERGED_REPOS[@]}"}
print_repo_group "skipped (dirty)" ${SKIPPED_DIRTY_REPOS[@]+"${SKIPPED_DIRTY_REPOS[@]}"}
print_repo_group "failed" ${FAILED_REPOS[@]+"${FAILED_REPOS[@]}"}

cd "${_HERE}"
if [[ $RECOVER_DIRTY == true ]]; then
	bash "$DOTFILES_UPDATE_HOOK" recover-dirty "$PREFIX" ${SKIPPED_DIRTY_REPOS[@]+"${SKIPPED_DIRTY_REPOS[@]}"}
fi
