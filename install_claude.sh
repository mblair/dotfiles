#!/usr/bin/env bash

set -euo pipefail

# shellcheck source=lib/cli-tools.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib/cli-tools.sh"
install_cli_tool mac claude
