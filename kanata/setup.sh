#!/usr/bin/env bash

set -e

SCRIPT_DIR="$(cd -- "${BASH_SOURCE[0]%"${BASH_SOURCE[0]##*/}"}." && pwd)"

source "${SCRIPT_DIR}/../shell/common/00_os.sh"
source "${SCRIPT_DIR}/../shell/common/01_logging.sh"

if [ -n "$IS_WIN" ]; then
  e_arrow "Not on Linux or macOS, skipping install kanata"
  exit 0
fi

if ! command -v kanata >/dev/null 2>&1; then
  if ! command -v brew >/dev/null 2>&1; then
    e_error "kanata is not installed and brew is not available"
    exit 1
  fi

  e_header "Installing kanata ⌨️"
  brew install kanata
fi

config_dir="${HOME}/.config/kanata"
mkdir -p "$config_dir"

target="${config_dir}/kanata.kbd"
source_file="${SCRIPT_DIR}/kanata.kbd"

if [ -e "$target" ] && [ ! -L "$target" ]; then
  TODAY="$(date)"
  e_arrow "Backing up $target to $target-${TODAY}"
  mv "$target" "$target-${TODAY}"
fi

e_arrow "Linking $target to $source_file"
ln -snf "$source_file" "$target"

if [ -z "$IS_LINUX" ]; then
  e_arrow "macOS needs root plus the Karabiner DriverKit driver, see"
  e_arrow "https://github.com/jtroo/kanata/blob/main/docs/setup-macos.md"
  exit 0
fi

if ! getent group input | grep -qw "$USER"; then
  e_header "Adding $USER to the input group"
  sudo usermod -aG input "$USER"

  # Fedora atomic keeps system groups in /usr/lib/group, so usermod only
  # updates /etc/gshadow and the membership never lands. Override /etc/group.
  if ! getent group input | grep -qw "$USER"; then
    gid="$(getent group input | cut -d: -f3)"
    e_arrow "usermod did not take, writing an /etc/group override"
    if grep -q '^input:' /etc/group; then
      sudo sed -i "s/^input:[^:]*:[^:]*:.*/input:x:${gid}:${USER}/" /etc/group
    else
      echo "input:x:${gid}:${USER}" | sudo tee -a /etc/group >/dev/null
    fi
  fi

  e_arrow "Log out and back in before starting kanata"
fi

if [ ! -w /dev/uinput ]; then
  # Bazzite and other systemd distros grant this through the uaccess udev tag
  if ! getent group uinput >/dev/null; then
    e_header "Creating the uinput group"
    sudo groupadd --system uinput
  fi

  e_arrow "Adding $USER to the uinput group"
  sudo usermod -aG uinput "$USER"

  e_header "Granting write access to /dev/uinput"
  sudo tee /etc/udev/rules.d/99-kanata-uinput.rules >/dev/null <<'EOF'
KERNEL=="uinput", MODE="0660", GROUP="uinput", OPTIONS+="static_node=uinput"
EOF
  sudo udevadm control --reload-rules
  sudo udevadm trigger
fi

e_header "Linking the kanata systemd user service"
systemd_dir="${HOME}/.config/systemd/user"
mkdir -p "$systemd_dir"
ln -snf "${SCRIPT_DIR}/kanata.service" "${systemd_dir}/kanata.service"

systemctl --user daemon-reload
systemctl --user enable kanata.service

e_success "Re-login for group membership, then: systemctl --user start kanata"
