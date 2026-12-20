---
name: dot-linux-wayland-keybindings-conflict-herdr-and-kitty
description: >
  Free the Super/Command key chords that GNOME on Wayland grabs before kitty and
  herdr receive them, and remap Caps Lock to an extra Ctrl. Use when a cmd-based
  shortcut from a macOS-tailored kitty or herdr config does nothing, opens GNOME
  UI instead, or fails to switch herdr tabs on a Linux GNOME session (Bazzite,
  Fedora, Ubuntu), or the user wants Caps Lock as Ctrl on Linux. Not for plain
  kitty or herdr config syntax questions.
---

# Free Super chords for kitty and herdr on GNOME Wayland

## Cause

- kitty maps `cmd` to Super on Linux
- GNOME on Wayland grabs Super chords in the compositor; the focused app never
  receives them, so no kitty or herdr setting can win
- Only chords present in GNOME's keybinding schemas collide. `cmd+k>e` and
  `cmd+alt+tab` are unaffected

## Collisions with a macOS-tailored kitty/herdr config

| Chord              | GNOME action                             | Freed for          |
| ------------------ | ---------------------------------------- | ------------------ |
| `<Super>h`         | `wm minimize`                            | herdr prefix       |
| `<Super>s`         | `shell toggle-quick-settings`            | `cmd+s`            |
| `<Super>n`         | `shell focus-active-notification`        | `cmd+n`            |
| `<Super>v`         | `shell toggle-message-tray`              | `cmd+v` paste      |
| `<Super>1..9`      | `shell switch-to-application-1..9`       | herdr `switch_tab` |
| `<Ctrl+Super>1..9` | `shell open-new-window-application-1..9` | unset first        |

Schemas: `wm` = `org.gnome.desktop.wm.keybindings`, `shell` =
`org.gnome.shell.keybindings`.

## Procedure

1. Confirm the session and list the grabs:

   ```bash
   echo "$XDG_CURRENT_DESKTOP $XDG_SESSION_TYPE"   # expect GNOME wayland
   gsettings list-recursively org.gnome.desktop.wm.keybindings | grep -i super
   gsettings list-recursively org.gnome.shell.keybindings | grep -i super
   ```

2. Compare that list with every `cmd+...` chord in `~/.config/kitty/kitty.conf`
   and `[keys]` in `~/.config/herdr/config.toml`. A chord collides only when no
   `<` follows: `cmd+h` collides, `cmd+k>h` does not
3. After confirming a collision, run the reassignment:

   ```bash
   d=~/projects/dotfiles/.agents/skills/dot-linux-wayland-keybindings-conflict-herdr-and-kitty
   "$d/scripts/reapply.sh"
   ```

   Idempotent; gsettings applies live, no logout

4. Test in kitty: `cmd+h` enters herdr prefix mode, `cmd+1..9` switch herdr
   tabs, `cmd+n` opens an OS window, `cmd+s` reaches the app

## What the script sets

- `minimize`, `toggle-quick-settings`, `focus-active-notification`,
  `toggle-message-tray`, `switch-to-application-1..9` move to their
  `<Control><Super>` variants; GNOME keeps every feature. `<Super>m` stays on
  `toggle-message-tray`
- `open-new-window-application-1..9` is unset first: it owns
  `<Control><Super>1..9` and would shadow the new switch keys
- Changes land in the user dconf database (`~/.config/dconf/user`): persistent
  across reboots and rpm-ostree image updates on Bazzite
- Not touched: `org.gnome.mutter overlay-key` (bare Super still opens the
  overview; it only fires when no chord follows), `mouse-button-modifier`,
  workspace and tiling keys, ibus `<Super>period`

## Sidebar keys

- `<Super>c` has no default GNOME grab: `map cmd+c copy_to_clipboard` needs no
  compositor change. `<Super>v` needs the script. Keep both in `kitty.conf`
- Revert a `ctrl+shift+c`/`ctrl+shift+v` workaround once the Super key is free

## Caps Lock as Ctrl

- Set the XKB option, not a per-app keymap: the compositor remaps the key, every
  app sees plain Ctrl, and it applies live
- One option covers every configured layout
- Run, then verify:

```bash
# ctrl:nocaps adds Ctrl; ctrl:swapcaps swaps the two keys instead.
gsettings set org.gnome.desktop.input-sources xkb-options "['ctrl:nocaps']"
gsettings get org.gnome.desktop.input-sources xkb-options
```

- The set replaces the whole `xkb-options` array. Extend the list when adding
  options such as `compose:ralt`
- Revert: `gsettings reset org.gnome.desktop.input-sources xkb-options`

## Gotchas

- GNOME Settings shows an empty row after reassignment; the keys still work
- `gsettings set ... "@as []"` unsets. `"[]"` needs the right type; keep the
  `@as` form for string arrays
- Never map a kitty or herdr chord to `<Control><Super>` anything: GNOME lives
  there now
- kitty only forwards a chord it does not map. Keep the kitty `map` line
  commented out when herdr owns the key, or herdr never sees it
- Keychron/Apple keyboards expose Command as Super. A firmware or desktop
  setting that swaps Super with Alt breaks every `cmd` chord in both configs
