# Kanata

Cross-platform keyboard remapper.

## Files

- `kanata.kbd` - remap config, symlinked as `~/.config/kanata/kanata.kbd`
- `kanata.service` - systemd user unit, symlinked as
  `~/.config/systemd/user/kanata.service`
- Root `bootstrap.sh` installs kanata (install group `kanata`: the brew package,
  plus `input` group and `/dev/uinput` access on Linux) and links the config and
  the service (link group `kanata`)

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
- macOS needs root plus the Karabiner DriverKit driver, see
  https://github.com/jtroo/kanata/blob/main/docs/setup-macos.md. bootstrap only
  installs and links it
- `/dev/uinput` needs no setup on Bazzite: udev grants it through the `uaccess`
  tag. The `input` group is the only missing piece
