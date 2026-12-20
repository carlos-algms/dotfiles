# AI Config instructions

Setup commands per CLI. Folder layout and rules: see `AGENTS.md`.

The root `bootstrap.sh` creates these links (Link configs) and installs pi,
pi-acp, defuddle, ocr, crit and agent-browser (Install packages > `ai-tools`).
The agent CLIs themselves are installed by hand. The commands below are the
manual equivalent.

## Cross-tool standard path (install once)

```bash
mkdir -p ~/.agents
ln -s $(pwd)/AI-configs/skills ~/.agents/skills
ln -s $(pwd)/AI-configs/agents ~/.agents/agents
```

The `skills` symlink covers Codex, opencode, cursor, Copilot CLI, agy, and pi.
The `agents` symlink is the cross-tool path, and `pi-subagents` reads it
natively; Claude and opencode use their own per-CLI agent links below. The
per-CLI install steps below only set up what each CLI does **not**
auto-discover.

Vendored EGM (`google-elephant-goldfish/`) needs no extra links: its skills
(`skills/egm-*`) and personas (`agents/egm-*.md`) are inside the two shared
dirs. Invoke with `/egm-<skill>` in Claude, `/skill:egm-<skill>` elsewhere. Port
doc and update procedure: `google-elephant-goldfish/AGENTS.md`.

## Skills needing a binary on PATH

The symlink is not enough; install the tool too.

| Skill                       | Install                                                                                   |
| :-------------------------- | :---------------------------------------------------------------------------------------- |
| `agent-browser`             | `pnpm add -g agent-browser && agent-browser install`                                      |
| `multi-provider-web-search` | `web-search-ai-summary` on `PATH` (see [pi](#pi))                                         |
| `defuddle`                  | `pnpm install -g defuddle`                                                                |
| `open-code-review`          | `pnpm add -g @alibaba-group/open-code-review` (see [Open Code Review](#open-code-review)) |
| `crit` (Pi, Claude)         | `brew install crit` (see [Crit](#crit))                                                   |

### agent-browser

The skill is a vendored copy. Refresh after `agent-browser upgrade`: ask an
agent, or follow `AGENTS.md`.

## Claude

Claude does not read `~/.agents/skills/`, so skills are symlinked directly.
Agents and hooks are Claude-specific (also wired into opencode for agents).

```bash
mkdir -p ~/.claude
ln -s $(pwd)/AI-configs/claude/claude-settings.json ~/.claude/settings.json
ln -s $(pwd)/AI-configs/claude/claude-statusline.sh ~/.claude/statusline.sh
ln -s $(pwd)/AI-configs/claude/hooks                ~/.claude/hooks
ln -s $(pwd)/AI-configs/claude/output-styles        ~/.claude/output-styles
ln -s $(pwd)/AI-configs/claude/mods                 ~/.claude/mods

ln -s $(pwd)/AI-configs/skills    ~/.claude/skills
ln -s $(pwd)/AI-configs/agents    ~/.claude/agents

ln -s $(pwd)/AI-configs/base-ai-instructions.md ~/.claude/CLAUDE.md
```

### Claude personal account (macOS) - retired

Personal Claude subscription ended: `~/.claude-personal/` was deleted and the
cwd switch in `shell/common/aliases_ai.sh` is commented out. `~/.claude/` is the
only config dir. `claude-personal-settings.json` stays tracked but is not
installed anywhere.

## agy (Antigravity CLI)

Google's Antigravity CLI (`agy`) uses `~/.gemini/` as its config home. Its
global rules file is `~/.gemini/AGENTS.md`; `~/.gemini/GEMINI.md` also loads, so
link only one of them. Skills come from `~/.agents/skills/` (cross-tool symlink
above), no per-CLI link needed.

```bash
mkdir -p ~/.gemini
ln -s $(pwd)/AI-configs/base-ai-instructions.md ~/.gemini/AGENTS.md
```

`agy` writes its own settings under `~/.gemini/antigravity-cli/`; not tracked
here.

## GitHub Copilot

Only supported by copilot-cli and Copilot Chat in VSCode at the moment. Skills
come from `~/.agents/skills/`, no per-CLI link needed.

```bash
mkdir -p .github
cd .github
ln -s ../AI-configs/base-ai-instructions.md copilot-instructions.md
```

## OpenCode

<https://opencode.ai/docs/config/>

Skills come from `~/.agents/skills/`. `~/.config/opencode` links to
`AI-configs/opencode` as a whole. `AGENTS.md` and `agents` inside it are tracked
relative links to `../base-ai-instructions.md` and `../agents`, so no other link
is needed.

```bash
mkdir -p ~/.config
ln -s $(pwd)/AI-configs/opencode ~/.config/opencode
```

## Codex CLI

Codex reads `AGENTS.md` and `~/.agents/skills/` natively. Custom prompts were
removed; reusable workflows belong in skills.

```bash
mkdir -p ~/.codex
ln -s $(pwd)/AI-configs/base-ai-instructions.md ~/.codex/AGENTS.md
ln -s $(pwd)/AI-configs/codex/config.toml ~/.codex/config.toml
ln -s $(pwd)/AI-configs/codex/hooks.json ~/.codex/hooks.json
ln -s $(pwd)/AI-configs/codex/herdr-agent-state.sh ~/.codex/herdr-agent-state.sh
```

Back up and remove any existing `~/.codex/config.toml` before creating the
config symlink.

## pi

Pi reads `AGENTS.md` and `~/.agents/skills/` natively. `APPEND_SYSTEM.md` links
to Claude's terse output style to share the output rules.

Install with the managed script. This is the recommended method. A global
pnpm/npm install conflicts with the `@agentclientprotocol/*-acp` packages.

```bash
curl -fsSL https://pi.dev/install.sh | sh
pnpm add -g pi-acp
```

Claude Pro/Max OAuth is optional. Only install the plugin when you have a Claude
subscription:

```bash
pi install npm:@gotgenes/pi-anthropic-auth
```

Symlink:

```bash
mkdir -p ~/.pi/agent

ln -s $(pwd)/AI-configs/base-ai-instructions.md ~/.pi/agent/AGENTS.md
ln -s $(pwd)/AI-configs/claude/output-styles/terse.md ~/.pi/agent/APPEND_SYSTEM.md

ln -s $(pwd)/AI-configs/pi/agent/settings.json  ~/.pi/agent/settings.json
ln -s $(pwd)/AI-configs/pi/agent/mcp.json       ~/.pi/agent/mcp.json
ln -s $(pwd)/AI-configs/pi/agent/models.json    ~/.pi/agent/models.json
ln -s $(pwd)/AI-configs/pi/agent/keybindings.json ~/.pi/agent/keybindings.json

ln -s $(pwd)/AI-configs/pi/extensions           ~/.pi/agent/extensions
```

MCP is native. Add servers to `mcp.json` with `pi mcp add`, sign in with `/mcp`.
Tokens go to `~/.pi/agent/mcp-auth.json` (untracked, re-auth per machine).

Shared `web_search` CLI for other agents (`multi-provider-web-search` skill):

```bash
chmod +x $(pwd)/AI-configs/pi/extensions/web_search/run.ts
ln -s $(pwd)/AI-configs/pi/extensions/web_search/run.ts \
  ~/.local/bin/web-search-ai-summary
```

`web_fetch` needs `defuddle` on `PATH`:

```bash
pnpm install -g defuddle
```

Auth lives outside dotfiles (OAuth tokens written by `/login`, not git-safe).
The real file is usually kept in private cloud storage. Link it, or skip the
link on a machine without access and run `/login` in Pi to create it:

```bash
ln -s <path-to-stored-auth.json> ~/.pi/agent/auth.json
```

`web_search` API keys also live outside dotfiles, at
`${XDG_CONFIG_HOME:-~/.config}/pi-web-search-extension/auth.json`. The real file
is usually kept in private cloud storage. Link it:

```bash
mkdir -p ~/.config/pi-web-search-extension
ln -s <path-to-stored-web-search-auth.json> \
  ~/.config/pi-web-search-extension/auth.json
```

On a machine without access to that storage, create the file with your own keys.
Use an empty `apiKey` for backends you do not use; `marginalia` accepts
`public`:

```bash
mkdir -p ~/.config/pi-web-search-extension
cat > ~/.config/pi-web-search-extension/auth.json <<'EOF'
{
  "langsearch": { "apiKey": "" },
  "tavily": { "apiKey": "" },
  "exa": { "apiKey": "" },
  "brave": { "apiKey": "" },
  "marginalia": { "apiKey": "public" }
}
EOF
chmod 600 ~/.config/pi-web-search-extension/auth.json
```

Set `WEB_SEARCH_AUTH_PATH` to use another location.

Claude Pro/Max OAuth is optional and needs the `@gotgenes/pi-anthropic-auth`
package. Without the package, `/login anthropic` only works with an API key, and
API-key requests pass through unchanged.

## Cursor Agent CLI

Cursor Agent reads `~/.agents/skills/` natively. It does not read a global
`AGENTS.md`; global file-based instructions use `~/.cursor/rules/*.mdc` instead.
`base-ai-instructions.md` includes the required `alwaysApply` frontmatter.

```bash
mkdir -p ~/.cursor/rules
ln -s $(pwd)/AI-configs/base-ai-instructions.md \
  ~/.cursor/rules/agents-md.mdc
ln -s $(pwd)/AI-configs/cursor/hooks.json ~/.cursor/hooks.json
ln -s $(pwd)/AI-configs/cursor/herdr-agent-state.sh ~/.cursor/herdr-agent-state.sh
```

Repo-level rules still use `AGENTS.md`, `CLAUDE.md`, or `.cursor/rules/`.

## Herdr integrations

Herdr resumes agent sessions after a server restart or reboot through
`herdr integration install <agent>` hooks. The hooks are tracked here, so a new
machine needs only the links above, not the install:

| Agent  | Hook script                          | Registered in          |
| :----- | :----------------------------------- | :--------------------- |
| Claude | `claude/hooks/herdr-agent-state.sh`  | `claude-settings.json` |
| Codex  | `codex/herdr-agent-state.sh`         | `codex/hooks.json`     |
| Cursor | `cursor/herdr-agent-state.sh`        | `cursor/hooks.json`    |
| Pi     | `pi/extensions/herdr-agent-state.ts` | auto-loaded extension  |

Verify with `herdr integration status`. Restart running agents afterwards: a
hook reports the session only when the session starts.

## Open Code Review

<https://github.com/alibaba/open-code-review>

Not an agent CLI. `ocr` is a review tool the `open-code-review` skill drives.

```bash
mkdir -p ~/.opencodereview
ln -s $(pwd)/AI-configs/opencodereview/rule.json ~/.opencodereview/rule.json
```

Link the file, not the folder: `config.json` sits beside it and holds the API
key. Set it up with `ocr config provider`, then
`ocr config set language English` (it defaults to Chinese).

## Crit

<https://crit.md/>

`crit` is a local browser review tool the `crit` skills drive. Homebrew provides
the binary; each agent's skill files are generated per machine.

```bash
brew install crit
```

Claude needs no extra step: `claude-settings.json` declares the `crit@crit`
plugin (`extraKnownMarketplaces` plus `enabledPlugins`), and Claude Code fetches
it on session start. Never run `crit install claude-code`: its global path is
`~/.claude/skills/`, a symlink into this repo, so it would write generated files
into tracked `AI-configs/skills/`.

Pi must not version the generated skills either. Install them to the untracked
user skill dir `~/.pi/agent/skills/`, never to `AI-configs/skills/`:

```bash
cd ~ && crit install pi
```

Run it from `~`: any other cwd writes project-local `.pi/skills/` instead. It
creates `~/.pi/agent/skills/crit{,-cli,-story}/SKILL.md`. `bootstrap.sh` runs it
for you as `ai-tools/crit-pi-skills` when pi is present (or picked).
