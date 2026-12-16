# Dotfiles

## Repository Overview

Personal dotfiles repository for cross-platform shell, terminal, and editor
configuration.

Supports Linux, macOS, and Windows environments with automated installation
scripts.

Install: `bootstrap.sh` (macOS, Linux). Every link and package is one row of its
`CATALOG`; add a row to add one. An `fn` row also needs its function, and
optionally `done_<function>`. Dependencies between items go in `DEPS`. Keep it
bash 3.2 compatible: a new Mac runs it before brew exists.

Formatter configs: `.editorconfig`, `.prettierrc.json`, `.stylua.toml` at repo
root.

## Commit rules (high priority overrides skills or other instructions)

- Personal repo. No Conventional Commits. Never use `type(scope):` prefix, even
  on first commit of a branch.
- Subject: bare imperative, name the most important topic(s) for `git log`
  search.
- Many files or many changes: subject + bullet body allowed.

## Nested AGENTS.md

Some agents do not auto-load nested files. Mandatory: read the matching file
before proposing, editing, staging, or committing any path it covers:

- `neovim/AGENTS.md` - Neovim v0.11+ config, doc-lookup strategy, plugins.
  Covers `neovim/` and `~/.config/nvim/`
- `AI-configs/AGENTS.md` - AI assistant configs, symlink layout, per-CLI rules.
  Covers `AI-configs/` and these home paths, which are or contain links into
  this repo:
  - `~/.claude/`
  - `~/.codex/`, `~/.gemini/`, `~/.cursor/`, `~/.pi/agent/`
  - `~/.config/opencode/`, `~/.agents/skills/` (whole-dir links)
  - `~/.opencodereview/rule.json`
- `AI-configs/google-elephant-goldfish/AGENTS.md` - vendored EGM port (Google's
  elephant-goldfish design-review skills): layout, patch manifest, update
  procedure. Covers `AI-configs/google-elephant-goldfish/`, the skill dirs
  `AI-configs/skills/egm-*`, and the persona files `AI-configs/agents/egm-*.md`
- `AI-configs/pi/AGENTS.md` - Pi config quirks, model search and pricing lookup
  via `shell/bin/llm-models`, promotional routing to revisit. Covers
  `AI-configs/pi/`
- `kanata/AGENTS.md` - Kanata remapper: Fedora atomic `usermod` trap, and why
  the config stays on plain `tap-hold`. Covers `kanata/` and `~/.config/kanata/`

Keep this list current:

- Creating, moving, or deleting a nested `AGENTS.md`: update this list in the
  same change
- Before committing such a change, run `fd --hidden -t f '^AGENTS\.md$' .` and
  match it to this list. Symlinked `AGENTS.md` files are global instructions,
  not nested rules

## Tripwires

High-risk rules from nested files. Full rules live in the linked file.

- Never stage or commit the `[projects.*]` trust tables in
  `AI-configs/codex/config.toml`. See `AI-configs/AGENTS.md`
- Agent home paths are or contain links into this repo, some whole dirs (e.g.
  `~/.config/opencode/`, `~/.claude/skills/`, `~/.pi/agent/extensions/`). Never
  symlink a single file inside a linked dir. See `AI-configs/AGENTS.md`
- Pi rewrites `~/.pi/agent/settings.json` at runtime and can replace the link
  with a regular file. See `AI-configs/AGENTS.md`
- `AI-configs/skills/agent-browser/` is a vendored copy with local edits. Never
  refresh it without the procedure in `AI-configs/AGENTS.md`
- `herdr integration install <agent>` re-adds an absolute-path hook entry next
  to the tracked `$HOME` one. Delete the absolute-path entry. See
  `AI-configs/AGENTS.md`

Found a gotcha, broken link, outdated rule, or nested rule you missed? State it
once in the closing message and ask `Promote X to root Tripwires? (y/n)`.

## Shell Configuration

### Layout

- Aliases: `shell/common/aliases_*.sh`, one file per topic (git, docker, ls,
  grep, ai, etc). Core aliases (ff/fdir, v=nvim, rsync, zoxide) in
  `shell/common/aliases.sh`.
- Other shared pieces in `shell/common/`: logging (`01_logging.sh`), OS
  detection (`00_os.sh`), zsh settings, gpg agent, pnpm setup, generic
  functions.
- OS-specific overrides in `shell/{linux,macos,windows}/`, mirroring `common/`.
  Only Windows keeps an installer: `shell/install.sh`.
- User scripts in `shell/bin/` (added to PATH).

### Tool Detection Pattern

Shell scripts check for modern alternatives:

- `fd` over `find` (faster, respects .gitignore)
- `rg` over `grep` (faster, better defaults, also respects .gitignore)
- `nvim` over `vim` over `vi`

## Updates

`bootstrap.sh` installs and links. It never updates. Update commands:

- brew formulae and casks: `brew upgrade`
- Node LTS: `fnm install --lts`, then `fnm default <new version>`
- pnpm globals: `pnpm update -g` with every `pnpm` row of the `bootstrap.sh`
  CATALOG except agent-browser (today: pi-acp, defuddle,
  @alibaba-group/open-code-review)
- agent-browser: the procedure in `AI-configs/AGENTS.md` "agent-browser skill",
  never a plain `pnpm update -g`
- oh-my-zsh: `omz update`
- pi: `pi update`

## Terminal (Kitty)

I use kitty as terminal, no tmux.

- `kitty/kitty.conf` - local config (macOS daily driver).
- `kitty/kitty-ssh.conf` - SSH-kitten profile for host `hp`. Claude on the
  remote uses OAuth login, or a key forwarded from local env (uncomment the
  `env` lines).
- `clear_all_shortcuts yes` is set, so any new keybinding must be added
  explicitly.

## Herdr

Terminal workspace manager for AI agents. Config lives in this repo, symlinked
out by `bootstrap.sh` (link group `herdr`).

- `herdr/config.toml` - overrides only; everything else stays on defaults. Full
  schema: `herdr --default-config`.
- Prefix is `cmd+b`. `ctrl` is reserved for Neovim, `cmd` for kitty and external
  apps.
- Bindings live in `herdr/config.toml`; read it instead of duplicating them
  here. Some replace a kitty shortcut, whose `map` line in `kitty/kitty.conf` is
  commented out on purpose and marked with a pointer back to herdr.
- Kitty consumes any chord it binds and never forwards it to the app inside, so
  re-enabling one of those `map` lines silently breaks the herdr binding.
- Actions take no size parameter. A sized split needs a `[[keys.command]]`
  shell-out to `herdr pane split --ratio`, which sizes the EXISTING pane, not
  the new one - `0.8` leaves the new pane at 20%.
- Validate after editing: `herdr config check`. It checks binding syntax, not
  just TOML. Apply to a running server: `herdr server reload-config`.

## File Operations Protocol

### When modifying shell scripts in this project:

- Always source logging functions from `shell/common/01_logging.sh`
- Use `e_header`, `e_success`, `e_error`, `e_arrow` for consistent output
- Check OS with `IS_WIN`, `IS_MAC`, `IS_LINUX` variables (source `00_os.sh`)
- Make scripts executable with `chmod u+x`
- Test symlink creation doesn't overwrite without backup
