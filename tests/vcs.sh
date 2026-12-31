#!/usr/bin/env bash
# All remotes, Git config and checkouts in this test are local fixtures.
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
# shellcheck source=../vcs.bash
source "$root/vcs.bash"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
export HOME="$tmp" XDG_CONFIG_HOME="$tmp/.config" GIT_CONFIG_NOSYSTEM=1 GIT_ALLOW_PROTOCOL=file
unset GIT_CONFIG_GLOBAL GIT_DIR GIT_WORK_TREE
export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.invalid
export GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.invalid

git init -q -b main source
echo base >source/file
git -C source add file
git -C source commit -qm init
git_ensure_repo ./source nested/repo
git_ensure_repo ./source nested/repo
[[ $(cd nested/repo && git_default_branch_for_remote origin) == main ]]
git -C nested/repo remote set-head origin -d
[[ $(cd nested/repo && git_default_branch_for_remote origin) == main ]]
git -C nested/repo remote set-url origin ../../source
git_ensure_repo ./source nested/repo
git init -q other
if git_ensure_repo ./other nested/repo; then exit 1; fi

# Exercise the two accepted historical URLs without contacting GitHub.
canonical=https://github.com/ohmyzsh/ohmyzsh.git
legacy=https://github.com/robbyrussell/oh-my-zsh
for url in "$canonical" "$legacy"; do
	git config --global --add "url.$tmp/source.insteadOf" "$url"
done
git_ensure_oh_my_zsh shell
[[ $(git -C shell config --get remote.origin.url) == "$canonical" ]]
git -C shell remote set-url origin "$legacy"
git_ensure_oh_my_zsh shell
git -C shell remote set-url origin "$legacy.git"
git config --global --add "url.$tmp/source.insteadOf" "$legacy.git"
git_ensure_oh_my_zsh shell
git -C shell remote set-url origin https://github.com/other/oh-my-zsh
if git_ensure_oh_my_zsh shell; then exit 1; fi

# A linked worktree uses a .git file. Operation paths can live elsewhere.
git -C source worktree add -qb topic "$tmp/linked"
git_is_linked_worktree linked
touch "$(git -C linked rev-parse --absolute-git-dir)/MERGE_HEAD"
[[ $(git_operation_reason linked) == merge ]]
[[ -z $(git_operation_reason source) ]]
git_update_one linked
[[ $(git -C linked branch --show-current) == topic ]]

# Failed pulls restore both staged and untracked work, leaving earlier stashes alone.
git_ensure_repo ./source work
echo prior >>work/file
git -C work stash push -q -m prior
saved=$(git -C work rev-parse refs/stash)
echo staged >work/extra
git -C work add extra
echo untracked >work/local
git -C work remote set-url origin "$tmp/unavailable"
if git_pull_with_stash work --include-untracked --ff-only; then exit 1; fi
[[ $(git -C work rev-parse refs/stash) == "$saved" ]]
[[ $(git -C work show :extra) == staged && $(cat work/local) == untracked ]]
git -C work remote set-url origin "$tmp/source"
git_pull_with_stash work --include-untracked --ff-only
[[ $(git -C work rev-parse refs/stash) == "$saved" ]]
[[ $(git -C work show :extra) == staged && $(cat work/local) == untracked ]]
echo mine >work/file
echo theirs >source/file
git -C source commit -qam changes
if git_pull_with_stash work --include-untracked --ff-only; then exit 1; fi
[[ $(git -C work show refs/stash:file) == mine ]]
[[ $(git -C work rev-parse 'stash@{1}') == "$saved" ]]

# git_update_one ignores expected skips and propagates infrastructure failures.
export HUMANIZER_REPO_URL="$tmp/source" HUMANIZER_DIR="$tmp/skills/humanizer"
bash "$root/lib/claude-skills.sh" humanizer
echo dirty >>"$HUMANIZER_DIR/file"
bash "$root/lib/claude-skills.sh" humanizer
git -C "$HUMANIZER_DIR" restore file
mv source offline
rc=0
bash "$root/lib/claude-skills.sh" humanizer || rc=$?
[[ $rc == 20 ]]

# Migrate only a verbatim legacy tail. Local settings retain precedence.
git config --global user.name 'Keep me'
cat "$root/gitconfig.server" >>~/.gitconfig
bash "$root/configure-server-git.sh"
cp ~/.gitconfig first
bash "$root/configure-server-git.sh"
cmp first ~/.gitconfig
[[ $(git config user.name) == 'Keep me' ]]
[[ $(git config alias.co) == checkout ]]
[[ $(git config --global --get-all include.path) == "$root/gitconfig.server" ]]
mv ~/.gitconfig regular
echo '# hand managed' >manual
ln -s manual ~/.gitconfig
if bash "$root/configure-server-git.sh"; then exit 1; fi
[[ -L ~/.gitconfig && $(cat manual) == '# hand managed' ]]
echo 'Git helper tests passed'
