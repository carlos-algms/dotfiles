# Carlos A. Gomes dotfiles

Dotfiles are used to customize and automate you daily work on the terminal using
scripts and aliases.

The "dotfiles" name is derived from the configuration files in Unix-like systems
that start with a dot.

#### e.g.:

- `.bash_aliases`
- `.gitconfig`

## Installation

### macOS and Linux

```bash
git clone https://github.com/carlos-algms/dotfiles.git
cd dotfiles
./bootstrap.sh
```

`bootstrap.sh` asks before it changes anything:

1. Without Homebrew, it only offers to install it. On Linux it first shows the
   build tools command for apt or dnf and asks again. It needs `sudo`. On macOS
   it then installs git and bash
2. Main menu: Link configs, Install packages. Pick one or both
3. Each action lists its groups, then each picked group lists its items. Arrows
   move, `x` toggles, `ctrl+a` selects all, Enter confirms. Items already linked
   or installed show as `(done)` and start unselected
4. When a picked item needs another one, it asks whether to add it
5. It shows the plan and asks before it runs. At the end it lists what was done,
   skipped and failed

Menus use [gum](https://github.com/charmbracelet/gum). Without gum in `PATH`,
the script downloads the release binary to a temp dir, checks its checksum and
deletes it on exit.

Links point into this repo. An existing file at a link target is moved to
`<target>-<YYYYmmdd-HHMMSS>` first. Installing oh-my-zsh replaces `~/.zshrc`;
the old file becomes `~/.zshrc.pre-oh-my-zsh`.

Coming from the old install scripts:

- Linux: remove the old copies that shadow brew's,
  `rm -f ~/.local/bin/{fzf,rg,yazi,zoxide,fd}; rm -rf ~/.local/share/fnm`
- Remove the dead links `~/.config/crush/crush.json` and `~/.gemini/GEMINI.md`

Updates are not part of the script. See `AGENTS.md` "Updates", mainly
`brew upgrade`.

### Windows

```bat
bootstrap.bat
```

Run `bootstrap.bat`, then in Git Bash `./shell/install.sh` for the eza theme.

## Other commands

```bash
# Sync neovim config via SSH
# Like a shared host like HostGator, GoDaddy, etc..
./neovim/sync-via-ssh.sh
```

---

## Author

| [![avatar]][site]       |
| ----------------------- |
| [Carlos A. Gomes][site] |

[avatar]:
  https://avatars2.githubusercontent.com/u/4634613?s=120&v=4
  'See more on my site.'
[site]: http://carlos-algms.github.io/
