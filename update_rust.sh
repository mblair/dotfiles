#!/usr/bin/env bash

set -xueo pipefail

if ! rustup update; then
	echo "rustup update failed; retrying."
	if rustup toolchain list | grep '^nightly-' >/dev/null; then
		echo "Reinstalling nightly toolchain (recover from partial install / conflicts)."
		rustup toolchain uninstall nightly 2>/dev/null || true
		rustup toolchain install nightly
	fi
	rustup update
fi

# Keep the global default on the rolling stable channel.
rustup default stable

# Use stable for installs even when the current directory pins an older toolchain.
rustup run stable cargo install cargo-edit superseedr bttf
rustup run stable cargo install cargo-shear --locked

# shellcheck source=lib/cargo.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib/cargo.sh"

# _rust_experiments_dir="${HOME}/matthewblair87@gmail.com - Google Drive/My Drive/experiments/rust"
# if [[ -d "${_rust_experiments_dir}" ]]; then
# 	for _project_path in "${_rust_experiments_dir}"/*; do
# 		if [[ -d "${_project_path}" ]]; then
# 			upgrade_cargo_project "${_project_path}" --prune
# 		fi
# 	done
# fi

upgrade_cargo_project "${HOME}/my_src/mattyb.rs" --prune
