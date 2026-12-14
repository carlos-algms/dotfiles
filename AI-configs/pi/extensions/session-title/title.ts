// Pure helpers for the session-title extension. No pi runtime imports, so
// `node --test` runs this module directly.

import type { SessionEntry } from '@earendil-works/pi-coding-agent';

export const MAX_MESSAGE_CHARS = 2000;
export const MAX_TITLE_CHARS = 80;
export const SYSTEM_PROMPT =
  'You name coding sessions. Output the title and nothing else: no preamble,' +
  ' no explanation, no quotes, no markdown, no trailing punctuation.';
export const INSTRUCTION =
  'Write a title for this coding session: at most six words.' +
  ' Reply with the title only.';

export const ATTEMPT_MARKER = 'session-title';

type ContentPart = { type: string; text?: string };

export function extractText(content: string | readonly ContentPart[]): string {
  if (typeof content === 'string') {
    return content.trim();
  }

  return content
    .flatMap((part) =>
      part.type === 'text' && typeof part.text === 'string' ? [part.text] : [],
    )
    .join(' ')
    .trim();
}

export function firstUserText(
  entries: readonly SessionEntry[],
): string | undefined {
  for (const entry of entries) {
    if (entry.type !== 'message' || entry.message.role !== 'user') {
      continue;
    }

    const text = extractText(entry.message.content);
    if (text.length > 0) {
      return text;
    }
  }

  return undefined;
}

export function hasAttemptMarker(entries: readonly SessionEntry[]): boolean {
  return entries.some(
    (entry) => entry.type === 'custom' && entry.customType === ATTEMPT_MARKER,
  );
}

export function buildTitlePrompt(text: string): string {
  const excerpt = text.slice(0, MAX_MESSAGE_CHARS);

  return `${INSTRUCTION}\n\nFirst message of the conversation:\n\n<message>\n${excerpt}\n</message>`;
}

export function cleanTitle(raw: string): string | undefined {
  const line = raw
    .split('\n')
    .map((part) => part.trim())
    .find((part) => part.length > 0);
  if (!line) {
    return undefined;
  }

  const stripped = line
    .replace(/^title\s*:\s*/i, '')
    .replace(/^["'`*_]+/, '')
    .replace(/["'`*_]+$/, '')
    .replace(/\s+/g, ' ')
    .trim();
  if (!stripped) {
    return undefined;
  }

  return stripped.length <= MAX_TITLE_CHARS
    ? stripped
    : stripped.slice(0, MAX_TITLE_CHARS).trim();
}
