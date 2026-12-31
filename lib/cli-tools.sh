#!/usr/bin/env bash

# The VPS uses native, manual upgrades. On macOS and Coder, rerun the installers.
install_cli_tool() (
	set -eo pipefail
	local host=$1 tool=$2 url shell=bash
	case "$host" in
	mac | coder | vps) ;;
	*)
		echo "Unknown CLI profile: $host" >&2; return 2
		;;
	esac

	shift 2
	case "$tool" in
	claude) url=https://claude.ai/install.sh ;;
	cursor-agent) url=https://cursor.com/install ;;
	agy) url=https://antigravity.google/cli/install.sh ;;
	agent-deck)
		# Use checksum-verified release binaries. The Go checksum service can lag.
		url=https://raw.githubusercontent.com/asheshgoplani/agent-deck/main/install.sh
		set -- --non-interactive
		if [[ $host != mac ]]; then
			set -- "$@" --skip-tmux-config
		fi
		;;
	rex)
		url=https://pkgs.superlogical.com/rex/install.sh
		shell="sh"
		;;
	tailscale)
		url=https://tailscale.com/install.sh
		shell="sh"
		;;
	*)
		echo "Unknown CLI: $tool" >&2; return 2
		;;
	esac

	if [[ $host == vps ]] && command -v "$tool" >/dev/null; then
		case "$tool" in
		rex | tailscale) ;; # Vendor APT repositories handle updates.
		*) "$tool" update || return ;;
		esac
	else
		curl -fsSL --compressed --retry 3 "$url" | "$shell" -s -- "$@" || return
	fi
	if [[ $host == vps ]]; then
		command -v "$tool"
	fi
)
