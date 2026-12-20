---
name: creating-skills
description: >
  Create, edit, split, review, or validate an agent skill: the folder and
  SKILL.md an agent auto-loads for one class of tasks. Use when the user asks to
  make, write, change, split, or validate a skill, turn a repeated workflow into
  one, or check a skill draft against skill format and quality rules.
---

# Creating skills

Rewrite the skill so an agent that has never seen the authoring session can run
its task class. Everything it needs is in the skill folder.

## Placement

- User-scope skill: `AI-configs/skills/<name>/`. `~/.agents/skills` and
  `~/.claude/skills` link here
- Repo-local skill: `.agents/skills/<name>/` in this repo. Agents auto-discover
  it only while working in this repo. Use it for skills tied to this repo's
  configs, tools, or hosts
- One folder per skill. Never add a per-CLI copy or a single-file symlink
- Vendored third-party skill: follow `AI-configs/COMPONENTS-sync.md`; never
  hand-edit it

## Capture

Ask, or extract from the conversation when it already holds the workflow:

1. Which task class the skill covers
2. The words users type for it
3. The output the agent must produce
4. Files, tools, credentials, or packages it needs
5. Which steps are fragile enough to fix exactly

Stop when the answers cover the task class. Do not interview for the skill
structure.

## Layout

```
<skill-name>/
├── SKILL.md            # required
├── references/<topic>.md
├── scripts/<tool>
├── assets/<file>
└── evals/evals.json
```

Add a bundled directory only when the skill uses it. Name files by content. Keep
README, CHANGELOG, and install notes out of the folder.

## Frontmatter

```yaml
---
name: <skill-name>
description: >
  <what it does>. Use when <contexts>.
---
```

- `name`: the directory name, lowercase letters, digits, hyphens, at most 64
  characters, no `anthropic`, no `claude`, no XML tags
- `description`: non-empty, at most 1024 characters, no XML tags
- Third person. Never `I`, `you`, or `our`
- Open with what the skill does, then `Use when <contexts>`
- Key use case first: the listing truncates `description` plus `when_to_use` at
  1,536 characters, and drops descriptions when a session carries many skills
- Write `Use when` for the contexts. Never `Triggers:`, `Load on`, a keyword
  list, or a list of trigger phrases
- The description is a routing signal, not documentation. Name the task class in
  the words a user would type. Keep out file names, commands, tool names,
  section names, step counts, and internal structure
- Add a negative clause when a nearby task class would otherwise match
- Put extra contexts in `when_to_use` when the harness reads it: it appends to
  `description` and counts against the same 1,536 characters
- Portable frontmatter stays inside `name`, `description`, `license`,
  `compatibility`, `metadata`, and `allowed-tools`. Any other key hard-fails
  packaging outside Claude Code
- Side effects run only on request: add `disable-model-invocation: true` to
  deploy, commit, send, and delete skills, and `user-invocable: false` to
  reference knowledge the user never summons
- `allowed-tools` covers only the skill's own bundled commands

## Description test

Write ten prompts in a user's words before editing the description:

- 5 should-trigger: one intent class, reworded, some without naming the domain
- 5 near-misses: shared keywords, different task class

Default: judge each prompt against the description alone. The author knows the
skill, so this judges the wording, not its effect on a fresh agent.

Escalate when the decision matters: send each prompt to a fresh session, then
search its transcript for a `read` tool call on `skills/<name>/SKILL.md`. Match
`toolCall` records only; the raw path also appears in the skill listing.

A missed should-trigger widens the contexts. A false near-miss adds a boundary
clause. Never copy a failed prompt's keywords into the description.

## Body

- Imperative sentences. One instruction per line
- Apply the value test to every line: would the agent get this wrong without it?
  Cut when no
- Calibrate per step: give the exact command where the step is fragile,
  destructive, or order-bound; give the goal and constraints where several
  approaches work
- State the rule. Never the reason, history, tradeoff, or an alternative the
  agent cannot use
- No narration: no restating the request, no progress commentary, no closing
  summary, no "let's"
- Keep exact commands, paths, flags, field names, and output samples unchanged
- Forward slashes in paths
- Order sections the way the agent executes them. Numbered steps for a sequence,
  a checklist for a long one
- One default. A second path only when a condition selects it
- Match fixed wording only where output consistency matters
- Reach a reference by its load condition: `read references/api-errors.md when
  the API returns non-200`, never `see references/`
- Stay under 500 lines. Past that, move the last section to
  `references/<topic>.md` and point to it from `SKILL.md`

## Gotchas

Keep a `## Gotchas` section in every skill that touches a real system. One line
per defect a run needed: environment fact, naming mismatch, false success
signal.

```markdown
## Gotchas

- `subscriptions` is append-only; take the highest `version`, not the latest
  `created_at`
- The gateway calls it `@request_id`; billing calls the same value `trace_id`
- Staging returns 200 before the webhook processes; read `payment_events`
```

Add an entry each time a run needs a correction. Keep the list in `SKILL.md`,
not in a reference file.

## Scripts

- Bundle a script when runs keep rewriting the same helper
- State intent: `run scripts/extract.py <file>`, or `read scripts/extract.py for
  the algorithm`
- Resolve its path with `${CLAUDE_SKILL_DIR}` where the harness expands it
- Handle missing input, permissions, and failure inside the script; never defer
  to the agent
- Name every constant whose value is a choice, and comment the choice

## Evals

Put prompts in `evals/evals.json`:

```json
{
  "skill_name": "<name>",
  "evals": [
    {
      "id": 1,
      "prompt": "<realistic request>",
      "expected_output": "<observable result>"
    }
  ]
}
```

Run each prompt in a fresh session twice: with the skill, then without it. Grade
only the difference. A prompt both runs pass does not test the skill.

## Isolation

A skill carries only knowledge for its own task class.

- Never copy in the authoring agent's system prompt, persona, output style, or
  this skill's rules
- Never copy in `AGENTS.md`, `CLAUDE.md`, `.cursor/rules`, or any project or
  user instruction file
- Never copy in machine state: absolute home paths, hostnames, usernames, branch
  names, dates, current versions, secrets
- Refer to files relative to the repository or the skill folder
- Repo conventions belong in the skill only when the skill's own task class
  needs them, and only the ones it needs

Read the draft once for leaked context. Delete every line that describes the
session, the authoring repo, or a preference the user did not choose for this
skill.

## Validate

- [ ] `name` matches the directory and passes the character rules
- [ ] `description` passes the length and point-of-view rules
- [ ] `description` states what and `Use when`, with no implementation detail
- [ ] the ten-prompt description test passes
- [ ] body under 500 lines
- [ ] every reference one level deep from `SKILL.md`, with its load condition
- [ ] invocation control set when the skill has side effects
- [ ] frontmatter keys stay inside the portable six, unless the skill is Claude
      Code only on purpose
- [ ] `## Gotchas` present for every skill that touches a real system
- [ ] no leaked system prompt, project instruction file, or session rule
- [ ] no rationale, narration, or restatement of what the model knows
- [ ] commands, paths, and field names exact
- [ ] steps in execution order, one default per decision
- [ ] evals include a prompt the baseline run fails

Report the skill path, `name`, the final `description`, and any check that still
fails.
