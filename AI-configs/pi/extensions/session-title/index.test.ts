// Drives the factory with a stub `pi`, so the cost invariant (one request per
// unnamed TUI session, none when named) is pinned without a provider.
// HERDR_ENV is cleared: the extension then skips the socket report entirely.

import assert from 'node:assert/strict';
import { mkdtempSync, rmSync } from 'node:fs';
import net from 'node:net';
import { test } from 'node:test';
import type {
  ExtensionAPI,
  ExtensionContext,
} from '@earendil-works/pi-coding-agent';
import sessionTitle from './index.ts';
import { ATTEMPT_MARKER, SYSTEM_PROMPT } from './title.ts';

delete process.env.HERDR_ENV;

type Handler = (event: unknown, ctx: ExtensionContext) => unknown;

type Reply = { text?: string; throws?: boolean; pending?: Promise<void> };

function assistantMessage(text: string) {
  return {
    role: 'assistant',
    content: [{ type: 'text', text }],
    stopReason: 'stop',
    provider: 'stub-provider',
    model: 'stub-model',
    usage: { input: 10, output: 5 },
  };
}

function setup(options: {
  mode?: string;
  name?: string;
  reply?: Reply;
  entries?: unknown[];
  cwd?: string;
}) {
  const handlers = new Map<string, Handler[]>();
  const state = {
    completions: 0,
    names: [] as string[],
    markers: [] as string[],
    usages: [] as unknown[],
    options: [] as unknown[],
    context: [] as unknown[],
    name: options.name,
  };
  const reply = options.reply ?? { text: 'Generated Topic' };

  const pi = {
    on(event: string, handler: Handler) {
      handlers.set(event, [...(handlers.get(event) ?? []), handler]);
    },
    getSessionName: () => state.name,
    setSessionName: (next: string) => {
      state.name = next;
      state.names.push(next);
    },
    appendEntry: (customType: string) => {
      state.markers.push(customType);
    },
    appendUsage: (record: unknown) => {
      state.usages.push(record);
    },
  } as unknown as ExtensionAPI;

  const ctx = {
    mode: options.mode ?? 'tui',
    model: { id: 'stub-model' },
    sessionManager: {
      getEntries: () => options.entries ?? [],
      getSessionId: () => 'stub-session',
      getCwd: () => options.cwd ?? '/home/carlos/projects/dotfiles',
    },
    modelRegistry: {
      streamSimple: (
        _model: unknown,
        context: unknown,
        streamOptions: unknown,
      ) => {
        state.completions += 1;
        state.context.push(context);
        state.options.push(streamOptions);
        return {
          result: async () => {
            await reply.pending;
            if (reply.throws) {
              throw new Error('provider down');
            }

            return assistantMessage(reply.text ?? 'Generated Topic');
          },
        };
      },
    },
  } as unknown as ExtensionContext;

  sessionTitle(pi);

  return {
    state,
    emit(event: string, payload: unknown = {}) {
      for (const handler of handlers.get(event) ?? []) {
        void handler(payload, ctx);
      }
    },
  };
}

async function waitFor(predicate: () => boolean, label: string) {
  for (let attempt = 0; attempt < 200; attempt += 1) {
    if (predicate()) {
      return;
    }
    await new Promise((resolve) => setTimeout(resolve, 5));
  }

  throw new Error(`timed out waiting for ${label}`);
}

const prompt = { source: 'interactive', text: 'Fix the herdr sidebar' };
const userMessageEntry = {
  type: 'message',
  message: { role: 'user', content: 'older prompt' },
};

test('no request outside the TUI', async () => {
  const { state, emit } = setup({ mode: 'print' });
  emit('input', prompt);
  emit('session_start', { reason: 'startup' });

  await new Promise((resolve) => setTimeout(resolve, 30));
  assert.equal(state.completions, 0);
});

test('no request or rename when the session is already named', async () => {
  const { state, emit } = setup({ name: 'Manual Name' });
  emit('input', prompt);

  await new Promise((resolve) => setTimeout(resolve, 30));
  assert.equal(state.completions, 0);
  assert.deepEqual(state.names, []);
});

test('one request and one rename for repeated inputs', async () => {
  const { state, emit } = setup({});
  emit('input', prompt);
  emit('input', { source: 'interactive', text: 'second prompt' });
  emit('agent_start', {});

  await waitFor(() => state.names.length === 1, 'the session name');
  assert.equal(state.completions, 1);
  assert.deepEqual(state.names, ['Generated Topic']);
});

test('a failed request is not retried', async () => {
  const { state, emit } = setup({ reply: { throws: true } });
  emit('input', prompt);

  await waitFor(() => state.completions === 1, 'the first attempt');
  emit('input', { source: 'interactive', text: 'second prompt' });

  await new Promise((resolve) => setTimeout(resolve, 30));
  assert.equal(state.completions, 1);
  assert.deepEqual(state.names, []);
});

test('slash commands and non-interactive sources do not spend the attempt', async () => {
  const { state, emit } = setup({});
  emit('input', { source: 'interactive', text: '/skill:goldfishes-review' });
  emit('input', { source: 'extension', text: 'injected prompt' });

  await new Promise((resolve) => setTimeout(resolve, 30));
  assert.equal(state.completions, 0);

  emit('input', prompt);
  await waitFor(() => state.names.length === 1, 'the session name');
  assert.equal(state.completions, 1);
});

test('a stored attempt marker blocks a second request after a reload', async () => {
  const marker = { type: 'custom', customType: ATTEMPT_MARKER };
  const { state, emit } = setup({ entries: [marker, userMessageEntry] });

  emit('session_start', { reason: 'reload' });
  emit('input', prompt);

  await new Promise((resolve) => setTimeout(resolve, 30));
  assert.equal(state.completions, 0);
  assert.deepEqual(state.names, []);
});

test('spends the attempt marker when it requests a title', async () => {
  const { state, emit } = setup({});
  emit('input', prompt);

  await waitFor(() => state.names.length === 1, 'the session name');
  assert.deepEqual(state.markers, [ATTEMPT_MARKER]);
});

test('records the request usage on the session', async () => {
  const { state, emit } = setup({});
  emit('input', prompt);

  await waitFor(() => state.names.length === 1, 'the session name');
  assert.deepEqual(state.usages, [
    {
      kind: 'session-title',
      provider: 'stub-provider',
      model: 'stub-model',
      usage: { input: 10, output: 5 },
    },
  ]);
});

test('requests a low-reasoning reply with a cap that fits thinking', async () => {
  const { state, emit } = setup({});
  emit('input', prompt);

  await waitFor(() => state.names.length === 1, 'the session name');
  assert.deepEqual(state.options, [
    {
      maxTokens: 4096,
      temperature: 0,
      reasoning: 'minimal',
      sessionId: 'stub-session',
      disableContinuation: true,
    },
  ]);
  assert.equal(
    (state.context[0] as { systemPrompt?: string }).systemPrompt,
    SYSTEM_PROMPT,
  );
});

test('records no usage when the request fails', async () => {
  const { state, emit } = setup({ reply: { throws: true } });
  emit('input', prompt);

  await waitFor(() => state.completions === 1, 'the first attempt');
  await new Promise((resolve) => setTimeout(resolve, 30));
  assert.deepEqual(state.usages, []);
});

async function herdrStub() {
  const dir = mkdtempSync('/tmp/session-title-');
  const socketPath = `${dir}/sock`;
  const requests: Array<{ params?: { tokens?: Record<string, unknown> } }> = [];
  const server = net.createServer((socket) => {
    socket.on('data', (chunk) => {
      for (const line of chunk.toString().split('\n').filter(Boolean)) {
        requests.push(JSON.parse(line));
      }
      socket.write('{"ok":true}\n');
    });
  });
  await new Promise<void>((resolve) => server.listen(socketPath, resolve));
  process.env.HERDR_ENV = '1';
  process.env.HERDR_PANE_ID = 'w1:p1';
  process.env.HERDR_SOCKET_PATH = socketPath;

  return {
    requests,
    async close() {
      delete process.env.HERDR_ENV;
      delete process.env.HERDR_PANE_ID;
      delete process.env.HERDR_SOCKET_PATH;
      await new Promise<void>((resolve) => server.close(() => resolve()));
      rmSync(dir, { recursive: true, force: true });
    },
  };
}

test('publishes the pi default folder title until a name exists', async () => {
  const herdr = await herdrStub();
  try {
    const { emit } = setup({ cwd: '/home/carlos/projects/agentic.nvim' });
    emit('session_start', { reason: 'startup' });
    await waitFor(() => herdr.requests.length === 1, 'the default topic');
    assert.deepEqual(herdr.requests[0]?.params?.tokens, {
      topic: 'π - agentic.nvim',
    });
  } finally {
    await herdr.close();
  }
});

test('publishes the topic from the TUI and clears it on quit', async () => {
  const herdr = await herdrStub();
  try {
    const { emit } = setup({ name: 'Topic Name' });
    emit('session_info_changed', {});
    await waitFor(() => herdr.requests.length === 1, 'the topic report');
    assert.deepEqual(herdr.requests[0]?.params?.tokens, {
      topic: 'Topic Name',
    });

    emit('session_shutdown', { reason: 'quit' });
    await waitFor(() => herdr.requests.length === 2, 'the topic clear');
    assert.deepEqual(herdr.requests[1]?.params?.tokens, { topic: null });
  } finally {
    await herdr.close();
  }
});

test('a print-mode child session never reports or clears the pane topic', async () => {
  const herdr = await herdrStub();
  try {
    const { emit } = setup({ mode: 'print', name: 'worker: fix auth' });
    emit('session_info_changed', {});
    emit('session_shutdown', { reason: 'quit' });

    await new Promise((resolve) => setTimeout(resolve, 50));
    assert.deepEqual(herdr.requests, []);
  } finally {
    await herdr.close();
  }
});

test('a name set while the request is in flight wins', async () => {
  let release = () => {};
  const pending = new Promise<void>((resolve) => {
    release = resolve;
  });
  const { state, emit } = setup({ reply: { pending } });

  emit('input', prompt);
  await waitFor(() => state.completions === 1, 'the request');

  state.name = 'Manual Name';
  state.names.push('Manual Name');
  release();

  await new Promise((resolve) => setTimeout(resolve, 30));
  assert.equal(state.name, 'Manual Name');
  assert.deepEqual(state.names, ['Manual Name']);
});
