# session-title

Pi extension. Names the session from its first user message, so the herdr
sidebar and pi's `/resume` picker show a topic instead of the raw prompt or a
bare folder name.

## What it does

- Takes the first prompt from the `input` event (source `interactive` only). On
  `session_start` and `agent_start` it falls back to the first user message in
  `ctx.sessionManager.getEntries()`, which covers a session that already had
  history when the extension loaded.
- Asks the session's own model (`ctx.model`, resolved through
  `ctx.modelRegistry.streamSimple`) for a title: at most six words,
  `maxTokens: 4096`, `temperature: 0`, `reasoning: 'minimal'`, `sessionId` from
  the session, `disableContinuation`, and a system prompt that demands the title
  alone. No separate model, no separate credentials.
- Records the request's token usage with `pi.appendUsage` so `/session` and the
  footer count the extra call.
- Calls `pi.setSessionName(title)` unless a name appeared while the request was
  in flight. Pi's own OSC 0 title becomes `π - <title> - <folder>`, and
  `/resume` lists the title instead of the raw prompt.
- Posts the same title to herdr as the pane's `topic` token over
  `HERDR_SOCKET_PATH` (`pane.report_metadata`), and again whenever the name
  changes, including a manual `/name`.
- Reports pi's default terminal title (`π - <folder>`) as the topic before any
  session name exists, and again after `/name` clears the name, so a fresh
  session's topic row is never blank.

## herdr config

The tracked `herdr/config.toml` already carries the row. herdr renders `$topic`
only where an agent row names it, so the token is invisible without this:

```toml
[ui.sidebar.agents.rows_by_agent]
pi = [["state_icon", "workspace"], ["$topic"], ["$summary"]]
```

Pi gets its own rows because its terminal title already carries
`π - <title> - <folder>`; showing both rows would repeat the topic under a
prefix. `/resume` always shows the plain title. The third row is pi-subagents'
progress label and stays empty otherwise.

The topic is its own token, not `summary`: pi-subagents owns `summary` and
`title-suffix` for the same pane and overwrites anything sharing that key. No
herdr integration for another agent publishes `summary` today (claude v11 and
opencode plugins call `pane.report_agent_session` only), so that row stays empty
for them.

## Gates

- `ctx.mode === "tui"` only, on every herdr report and clear too. Print, JSON,
  and RPC runs have no pane to render in. pi-subagents loads this extension into
  its child sessions in `print` mode with the parent's `HERDR_*` env inherited:
  the child sets its own `worker: …` session name and emits `session_shutdown`
  with `quit`, so an ungated report renames the parent's topic and an ungated
  clear erases it.
- Skips when the session already has a name, checked again after the request
  returns so a `/name` issued meanwhile wins.
- One attempt per session. `pi.appendEntry` records the attempt in the session,
  so `/reload` cannot buy a second request. A failed call is not retried, so a
  down provider cannot bill every turn.
- `input` events whose text starts with `/` and sources other than `interactive`
  do not spend the attempt: the event carries raw text, so `/skill:foo` would
  become the title.
- Errors are swallowed. Naming is cosmetic and must never break a turn.

## Pitfalls found

- `agent_start` runs **before** the user message is written to the session
  (`getEntries()` holds only `model_change` / `thinking_level_change`). The
  first prompt therefore comes from the `input` event.
- `ctx.modelRegistry.complete()` must receive `sessionId`. `opencode-go` routes
  on the `x-opencode-session` header that pi derives from it, and a request
  without it fails with `400 MissingSessionID`.
- A 200-token cap truncates reasoning models at `length` before any title text
  exists, so no name is set. The cap is 4096 and `reasoning: 'minimal'` keeps
  thinking short; streamSimple carries the provider-neutral `reasoning` option
  that `complete()` lacks.
- A pane outlives the pi session in it, so a `topic` token left behind would
  show in whatever runs there next. It is cleared on `session_shutdown` with
  `reason: "quit"` (best effort, no delivery guarantee on exit) and re-cleared
  on the next `session_start` that has no name.

## Tests

```bash
node --test 'AI-configs/pi/extensions/session-title/*.test.ts'
```

`title.test.ts` covers the text helpers. `index.test.ts` drives the factory with
a stub `pi` and pins the cost gates: no request outside the TUI, none when
named, one per session across repeated inputs, none after a failure, none for a
slash command, none after a reload that carries the attempt marker, the usage
record, a manual rename winning the race, and no herdr report or clear from a
`print`-mode child session.

## Design notes

- The title comes from the session model rather than a cheap classifier because
  a second provider means a second credential, a second bill, and a second
  failure mode. `maxTokens` is the cost bound instead.
- The herdr report is display-only metadata, not the terminal title, so it never
  races pi's own `updateTerminalTitle()` and needs no re-assert after resume or
  a model change.
- A failed report is retried once (500 ms, then 1500 ms, as the managed
  `herdr-agent-state.ts` does) and `reported` advances only on a reply, so one
  lost socket write does not blank the row for the session.
- A fresh session has no session name (`pi.getSessionName()` is undefined), so
  `fallbackTopic` mirrors pi's hard-coded terminal title `π - <folder>`
  (`interactive-mode.js` `updateTerminalTitle`). It repeats the workspace folder
  shown in row 1 by design, matching what pi itself displays.
- `herdrTarget`/`sendOnce` duplicate the socket gate in `herdr-agent-state.ts`.
  That file is reinstalled by `herdr integration install pi`, so the copy stays;
  a herdr protocol change has to be applied here too.

## Limitations

- The title is generated from the first message only, so a session that pivots
  keeps its original name; rename with `/name`, which re-reports the token.
- If the report cannot be delivered, the pi row collapses to
  `state_icon · workspace`: the override replaces the default rows, so there is
  no terminal-title fallback row.
- Outside herdr — `HERDR_ENV` not `1`, or `HERDR_SOCKET_PATH` / `HERDR_PANE_ID`
  unset — the naming still runs and only the report is skipped.
