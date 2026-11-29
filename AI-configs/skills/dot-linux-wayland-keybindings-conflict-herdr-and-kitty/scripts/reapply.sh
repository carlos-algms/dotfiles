#!/usr/bin/env bash
# Free Super+H, Super+S, Super+N, Super+1..9 from GNOME and move them to
# Ctrl+Super. Idempotent. See SKILL.md.
set -euo pipefail

gsettings set org.gnome.desktop.wm.keybindings minimize "['<Control><Super>h']"
gsettings set org.gnome.shell.keybindings toggle-quick-settings "['<Control><Super>s']"
gsettings set org.gnome.shell.keybindings focus-active-notification "['<Control><Super>n']"
gsettings set org.gnome.shell.keybindings toggle-message-tray "['<Control><Super>v', '<Super>m']"

for i in 1 2 3 4 5 6 7 8 9; do
  # Ctrl+Super+N first: it would shadow the switch-to-application keys below.
  gsettings set org.gnome.shell.keybindings open-new-window-application-$i "@as []"
  gsettings set org.gnome.shell.keybindings switch-to-application-$i "['<Control><Super>$i']"
done

# Caps Lock as an extra Ctrl. Replaces the whole array: extend the list instead
# when adding more XKB options.
gsettings set org.gnome.desktop.input-sources xkb-options "['ctrl:nocaps']"
