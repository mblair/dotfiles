#!/usr/bin/env bash
# Server defaults come first so a machine's explicit settings still win.
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
server=${1:-$here/gitconfig.server}
git config --file "$server" --get user.name >/dev/null
if git config --global --type=path --get-all include.path | grep -Fx -- "$server" >/dev/null; then
	exit 0
fi

python3 - "$server" <<'PY'
import os
from pathlib import Path
import stat
import subprocess
import sys

source = Path(sys.argv[1]).absolute()
target = Path.home() / ".gitconfig"
xdg = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config") / "git/config"
if os.environ.get("GIT_CONFIG_GLOBAL"):
    target = Path(os.environ["GIT_CONFIG_GLOBAL"])
elif not target.exists() and not target.is_symlink() and xdg.exists():
    target = xdg

if target.is_symlink() or (target.exists() and not target.is_file()) or target.resolve() == source.resolve():
    sys.exit(f"Leaving managed Git configuration unchanged: {target}")

target.parent.mkdir(parents=True, exist_ok=True)
lock = target.with_name(target.name + ".lock")
# Acquire Git's normal lock before reading, then install the validated file atomically.
fd = os.open(lock, os.O_CREAT | os.O_EXCL | os.O_WRONLY, 0o600)
try:
    os.close(fd)
    original = target.read_bytes() if target.exists() else b""
    defaults = source.read_bytes()
    # Older Coder updaters appended this file. Never strip an edited copy.
    if original == defaults or original.endswith(b"\n" + defaults):
        original = original[:-len(defaults)]
    subprocess.run(["git", "config", "--file", lock, "--add", "include.path", source], check=True)
    with lock.open("ab") as out:
        out.write(original)
    subprocess.run(["git", "config", "--file", lock, "--includes", "--list"],
                   check=True, stdout=subprocess.DEVNULL)
    if target.exists():
        lock.chmod(stat.S_IMODE(target.stat().st_mode))
    lock.replace(target)
except BaseException:
    lock.unlink(missing_ok=True)
    raise
PY
