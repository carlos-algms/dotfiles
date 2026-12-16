# Kanata

Cross-platform keyboard remapper.

## Files

- `kanata.kbd` - remap config, symlinked as `~/.config/kanata/kanata.kbd`
- `kanata.service` - systemd user unit, symlinked as
  `~/.config/systemd/user/kanata.service`
- Root `bootstrap.sh` installs kanata (install group `kanata`: the brew package,
  `input` group and `/dev/uinput` access on Linux, Karabiner DriverKit driver on
  macOS) and links the config and service (link group `kanata`: config, systemd
  unit on Linux, root LaunchDaemon on macOS)

## Quirks

- On Fedora atomic (Bazzite), `usermod -aG <group>` silently no-ops for groups
  defined in the image. `input` lives in `/usr/lib/group` and
  `/etc/nsswitch.conf` has `files altfiles systemd`, so `usermod` writes only
  `/etc/gshadow` while `/etc/group` keeps no membership. Verify with
  `getent group input | grep -w $USER`, never with the `usermod` exit code, and
  fix by appending `input:x:104:carlos` to `/etc/group`
- The config uses `tap-hold-tap-keys` on purpose: listed keys force a tap,
  everything else waits for the timeout like plain `tap-hold`. Do not switch it
  to `tap-hold-opposite-hand` or add `tap-hold-require-prior-idle`: both forbid
  the intended `d`+`f` and `j`+`k` same-hand chords, and idle detection also
  breaks word-initial `it`, `end`, `word` and `own` on the top-row mod keys
- `process-unmapped-keys yes` is load-bearing. Only processed keys are queued
  while a tap-hold is undecided, which is what lets hold-`s` open the nav layer
  without eating the `s` in words like `should`
- `RestartSec` and `StartLimitBurst` stop a permanently failing kanata, one with
  no `/dev/input` access, from burning the login with a 100 ms restart loop
- `ExecStartPre` waits for `/dev/uinput` to become writable. The `uaccess` ACL
  lands a second or two after the user manager starts, so without the wait the
  first attempt at every boot dies with `Permission denied` and `Restart` covers
  it. The wait makes the first attempt succeed; `TimeoutStartSec=30` bounds it
- The systemd user manager caches its process groups at its own start, so a
  group added later needs more than a graphical logout. Check
  `rg ^Groups /proc/$(pgrep -u $USER -f 'systemd --user' | head -1)/status`.
  `systemctl --user show` and `id` read NSS and will both look correct while the
  manager still lacks the group. Fix with `loginctl terminate-user $USER` or a
  reboot, not another logout
- macOS driver version must match kanata: driver v6.2.0 (protocol 5) for kanata
  before 1.13.0, v8.0.0 (protocol 7) from 1.13.0. `bootstrap.sh` picks the
  version from `kanata --version`. See
  https://github.com/jtroo/kanata/blob/main/docs/setup-macos.md
- On macOS 27.3+, the old Accessibility grant moved to **System & App Protection
  Override** (called Device Control and Data Access on 27.0-27.2). The
  Accessibility pane only accepts Apple-entitled assistive apps. Grant Input
  Monitoring and that permission manually; a root LaunchDaemon cannot prompt
  for TCC permissions
- Kanata 1.12.0 prints `virtual_hid_keyboard_ready true` to stdout every second
  and `--quiet` does not stop it. The macOS LaunchDaemon sends stdout to
  `/dev/null` and keeps stderr in `/opt/homebrew/var/log/kanata.log`
- On macOS the F-row must be mapped explicitly. Without it brightness, volume,
  and media keys stop working while kanata grabs the keyboard; see issues #975
  and #1141
- `/dev/uinput` needs no setup on Bazzite: udev grants it through the `uaccess`
  tag. The `input` group is the only missing piece
