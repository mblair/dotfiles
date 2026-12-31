#!/usr/bin/env bash
# Source after the initial Git checkout. Host scripts own repository setup,
# purge lists, unattended upgrades and whether to upgrade before or after installs.

ubuntu_apt() {
	local -a cmd=(env DEBIAN_FRONTEND=noninteractive)
	if ((EUID != 0)); then
		cmd=(sudo "${cmd[@]}")
	fi
	if [[ $1 == update ]]; then
		cmd+=(timeout "${APT_UPDATE_TIMEOUT:-5m}")
	fi
	"${cmd[@]}" apt-get \
		-o "Acquire::http::Timeout=${APT_ACQUIRE_TIMEOUT:-30}" \
		-o "Acquire::https::Timeout=${APT_ACQUIRE_TIMEOUT:-30}" \
		-o "Acquire::Retries=${APT_RETRIES:-3}" \
		-o "DPkg::Lock::Timeout=${APT_LOCK_TIMEOUT:-300}" \
		-o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold "$@"
}

ubuntu_update() {
	ubuntu_apt update --error-on=any
}

ubuntu_upgrade() {
	ubuntu_apt -y dist-upgrade
	ubuntu_apt -y autoremove
}

ubuntu_install_base() {
	ubuntu_apt install -y autojump bubblewrap nload reptyr ripgrep shellcheck \
		vim-nox vim-solarized btop zsh-syntax-highlighting "$@"
}

ubuntu_report_reboot() {
	if [[ -f /run/reboot-required ]]; then
		echo "Reboot required. Schedule it separately."
		if [[ -r /run/reboot-required.pkgs ]]; then
			sort -u /run/reboot-required.pkgs
		fi
	else
		echo "Ubuntu has not requested a reboot."
	fi
}
