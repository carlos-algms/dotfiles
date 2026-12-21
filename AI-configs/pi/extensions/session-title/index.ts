// Names the session from its first user message, using the session's own model,
// and reports that name to herdr as the pane's `topic` token so the sidebar rows
// show the topic alone. One request per unnamed TUI session; headless runs,
// RPC callers, and subagents never pay for a title.

import net from 'node:net';
import path from 'node:path';
import type {
  ExtensionAPI,
  ExtensionContext,
} from '@earendil-works/pi-coding-agent';
import {
  ATTEMPT_MARKER,
  buildTitlePrompt,
  cleanTitle,
  firstUserText,
  hasAttemptMarker,
  SYSTEM_PROMPT,
} from './title.ts';

// Reasoning models spend output tokens on thinking before any title text, so a
// small cap ends the request at `length` with nothing to clean. The cap is only
// an upper bound: the title itself is a few tokens.
const MAX_TITLE_TOKENS = 4096;
const REPORT_TIMEOUT_MS = 500;
const REPORT_RETRY_TIMEOUT_MS = 1500;
const REPORT_SOURCE = 'pi:session-title';
// Custom pane token, not `summary`: pi-subagents publishes `summary` and
// `title-suffix` for the same pane (docs/extension-api.md "Herdr integration"),
// so sharing the key would overwrite the topic during every subagent run.
const TOPIC_TOKEN = 'topic';

type HerdrTarget = { endpoint: string; paneId: string };

function herdrTarget(): HerdrTarget | undefined {
  const socketPath = process.env.HERDR_SOCKET_PATH;
  const paneId = process.env.HERDR_PANE_ID;
  if (process.env.HERDR_ENV !== '1' || !socketPath || !paneId) {
    return undefined;
  }

  const endpoint =
    process.platform === 'win32' ? `\\\\.\\pipe\\${socketPath}` : socketPath;

  return { endpoint, paneId };
}

let reportSeq = Date.now() * 1000;

function sendOnce(
  target: HerdrTarget,
  request: unknown,
  timeoutMs: number,
): Promise<boolean> {
  return new Promise((resolve) => {
    let settled = false;
    const finish = (delivered: boolean) => {
      if (settled) {
        return;
      }
      settled = true;
      socket.destroy();
      resolve(delivered);
    };

    const socket = net.createConnection(target.endpoint);
    const timer = setTimeout(() => finish(false), timeoutMs);
    timer.unref?.();
    socket.on('error', () => finish(false));
    socket.on('end', () => finish(false));
    socket.on('data', () => finish(true));
    socket.on('connect', () => socket.write(`${JSON.stringify(request)}\n`));
  });
}

/**
 * Post the session name as herdr's `topic` pane token, or clear it with null.
 * Resolves true only when herdr answered, so the caller can retry later instead
 * of marking an undelivered value as reported.
 */
async function reportTopic(value: string | null): Promise<boolean> {
  const target = herdrTarget();
  if (!target) {
    return false;
  }

  reportSeq += 1;
  const request = {
    id: `${REPORT_SOURCE}:${Date.now()}:${Math.random().toString(36).slice(2)}`,
    method: 'pane.report_metadata',
    params: {
      source: REPORT_SOURCE,
      pane_id: target.paneId,
      seq: reportSeq,
      tokens: { [TOPIC_TOKEN]: value },
    },
  };

  if (await sendOnce(target, request, REPORT_TIMEOUT_MS)) {
    return true;
  }

  return sendOnce(target, request, REPORT_RETRY_TIMEOUT_MS);
}

async function generateTitle(
  pi: ExtensionAPI,
  ctx: ExtensionContext,
  text: string,
): Promise<string | undefined> {
  const model = ctx.model;
  if (!model) {
    return undefined;
  }

  // Same model and credentials as the session. `reasoning: 'minimal'` keeps
  // thinking from eating the output cap; `sessionId` routes opencode-go
  // (x-opencode-session); `disableContinuation` keeps this out-of-band request
  // from replacing the session's server-side thread.
  const message = await ctx.modelRegistry
    .streamSimple(
      model,
      {
        systemPrompt: SYSTEM_PROMPT,
        messages: [
          {
            role: 'user',
            content: buildTitlePrompt(text),
            timestamp: Date.now(),
          },
        ],
      },
      {
        maxTokens: MAX_TITLE_TOKENS,
        temperature: 0,
        reasoning: 'minimal',
        sessionId: ctx.sessionManager.getSessionId(),
        disableContinuation: true,
      },
    )
    .result();
  if (message.stopReason === 'error' || message.stopReason === 'aborted') {
    return undefined;
  }

  // The request is not part of the conversation, so its cost has to be recorded
  // explicitly or `/session` and the footer under-count the session.
  pi.appendUsage({
    kind: 'session-title',
    provider: message.provider,
    model: message.model,
    usage: message.usage,
  });

  const raw = message.content
    .flatMap((part) => (part.type === 'text' ? [part.text] : []))
    .join('\n');

  return cleanTitle(raw);
}

export default function sessionTitle(pi: ExtensionAPI): void {
  let attempted = false;
  // Last value herdr acknowledged; undefined means nothing was delivered yet.
  let reported: string | null | undefined;

  // Pi's free session has no name, so its terminal title is the hard-coded
  // fallback `<app> - <cwd basename>` (`π - <folder>`). Report that exact title
  // so a fresh session fills the topic row with what pi itself shows.
  function fallbackTopic(ctx: ExtensionContext): string | undefined {
    try {
      const cwd = ctx.sessionManager.getCwd?.();
      if (!cwd) {
        return undefined;
      }
      const folder = path.basename(cwd);
      return folder ? `π - ${folder}` : undefined;
    } catch {
      return undefined;
    }
  }

  async function reportCurrentName(ctx: ExtensionContext): Promise<void> {
    const name = pi.getSessionName() ?? fallbackTopic(ctx) ?? null;
    if (name === reported) {
      return;
    }

    if (await reportTopic(name)) {
      reported = name;
    }
  }

  async function maybeName(
    ctx: ExtensionContext,
    text?: string,
  ): Promise<void> {
    // Only interactive panes reach a sidebar, so only they may spend a request.
    if (ctx.mode !== 'tui') {
      return;
    }

    await reportCurrentName(ctx);
    if (attempted || pi.getSessionName()) {
      return;
    }

    // `agent_start` runs before the user message is written to the session, so
    // the first prompt arrives through the `input` event; entries only cover a
    // session that already had history when this extension loaded.
    const first = text ?? firstUserText(ctx.sessionManager.getEntries());
    if (!first) {
      return;
    }

    try {
      attempted = true;
      // Stored in the session, so a `/reload` cannot buy a second request.
      pi.appendEntry(ATTEMPT_MARKER, { attempted: true });
      const title = await generateTitle(pi, ctx, first);
      // A `/name` issued while the request was in flight owns the session name.
      if (title && !pi.getSessionName()) {
        pi.setSessionName(title);
      }
    } catch {
      // Naming is cosmetic: never surface a failure into the user's turn.
    }
  }

  pi.on('input', (event, ctx) => {
    // The input event carries raw, unexpanded text, so `/skill:...` and
    // `/template` would be titled literally. Non-interactive sources are not
    // the user's own prompt either.
    if (
      event.source !== 'interactive' ||
      event.text.trimStart().startsWith('/')
    ) {
      return;
    }

    void maybeName(ctx, event.text).catch(() => {});
  });
  pi.on('session_start', (_event, ctx) => {
    attempted = hasAttemptMarker(ctx.sessionManager.getEntries());
    void maybeName(ctx).catch(() => {});
  });
  // Retries naming once the expanded prompt is in the session history, which is
  // the only path left when the first input was skipped above.
  pi.on('agent_start', (_event, ctx) => {
    void maybeName(ctx).catch(() => {});
  });
  // Covers this extension's own setSessionName and a manual `/name`.
  // Subagent sessions load this extension too, in `print` mode, with the
  // parent's HERDR_* env inherited and their own `worker: …` session name, so
  // only the pane's TUI session may publish its name as the pane topic.
  pi.on('session_info_changed', (_event, ctx) => {
    if (ctx.mode !== 'tui') {
      return;
    }

    void reportCurrentName(ctx).catch(() => {});
  });
  // A pane outlives the pi session in it, so drop the topic on quit instead of
  // leaving it for whatever runs there next. Reload and session switches
  // re-report immediately, so clearing those would race the new value. The TUI
  // gate keeps a subagent child's `quit` shutdown from clearing the parent
  // pane's topic.
  pi.on('session_shutdown', (event, ctx) => {
    if (ctx.mode !== 'tui' || event.reason !== 'quit') {
      return;
    }

    void reportTopic(null).catch(() => {});
  });
}
