#!/usr/bin/env bash
# Windows (Git Bash) only. macOS and Linux use ./bootstrap.sh
set -euo pipefail

SCRIPT_DIR="$(cd -- "${BASH_SOURCE[0]%"${BASH_SOURCE[0]##*/}"}." && pwd)"

source "${SCRIPT_DIR}/common/00_os.sh"
source "${SCRIPT_DIR}/common/01_logging.sh"

if [[ -z "$IS_WIN" ]]; then
    e_error "Windows only. On macOS and Linux run ./bootstrap.sh"
    exit 1
fi

"${SCRIPT_DIR}/windows/install-windows.sh"

e_arrow Setup EZA theme
mkdir -p "$HOME/.config/eza"
ln -snf "$SCRIPT_DIR/eza-theme.yml" "$HOME/.config/eza/theme.yml"
e_success "EZA theme setup done"

e_success "Done installing shell configs"
