#!/usr/bin/env bash

# --prune limits upgrades to this manifest, removes unused dependencies
# with cargo-shear, and runs cargo check only if the manifest changed.
upgrade_cargo_project() (
	local _project_path=$1
	local _mode=${2:-}
	local _manifest=Cargo.toml
	local _before _after _status=0
	local -a _args=(--incompatible)

	[[ -d "${_project_path}" ]] || return 0
	cd "${_project_path}" || return 1
	if [[ ! -f "${_manifest}" ]]; then
		[[ -f cargo.toml ]] || return 0
		_manifest=cargo.toml
	fi

	cargo clean
	cargo update || true
	if [[ "${_mode}" == --prune ]]; then
		_before=$(shasum -a 256 "${_manifest}")
		_args+=(--recursive false)
	fi
	if grep -Eq '^[[:space:]]*tokio-quiche[[:space:]]*=' "${_manifest}" && grep -Eq '^[[:space:]]*boring[[:space:]]*=' "${_manifest}"; then
		_args+=(--exclude boring)
	fi
	cargo upgrade "${_args[@]}"

	if [[ "${_mode}" == --prune ]]; then
		cargo shear --fix || _status=$?
		if [[ "${_status}" -gt 1 ]]; then
			return "${_status}"
		fi
		_after=$(shasum -a 256 "${_manifest}")
	fi
	if [[ "${_mode}" != --prune || "${_before}" != "${_after}" ]]; then
		cargo check || true
	fi
	cargo clean
)
