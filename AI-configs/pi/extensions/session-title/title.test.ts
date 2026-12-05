import assert from 'node:assert/strict';
import { test } from 'node:test';
import {
  buildTitlePrompt,
  cleanTitle,
  extractText,
  firstUserText,
  MAX_TITLE_CHARS,
} from './title.ts';
import type { SessionEntry } from '@earendil-works/pi-coding-agent';

function userEntry(content: string | { type: string }[]): SessionEntry {
  return {
    type: 'message',
    id: 'e1',
    parentId: null,
    timestamp: '2026-01-01T00:00:00.000Z',
    message: { role: 'user', content, timestamp: 0 },
  } as unknown as SessionEntry;
}

function assistantEntry(content: string): SessionEntry {
  return {
    type: 'message',
    id: 'e2',
    parentId: null,
    timestamp: '2026-01-01T00:00:00.000Z',
    message: { role: 'assistant', content, timestamp: 0 },
  } as unknown as SessionEntry;
}

test('extractText trims string content', () => {
  assert.equal(extractText('  hi  '), 'hi');
});

test('extractText joins text parts and skips images', () => {
  assert.equal(
    extractText([
      { type: 'image' },
      { type: 'text', text: 'first' },
      { type: 'text', text: 'second' },
    ]),
    'first second',
  );
});

test('firstUserText ignores non-user entries and empty user text', () => {
  const entries = [
    assistantEntry('assistant says'),
    userEntry('   '),
    userEntry('the real prompt'),
  ];

  assert.equal(firstUserText(entries), 'the real prompt');
});

test('firstUserText returns undefined without a user message', () => {
  assert.equal(firstUserText([assistantEntry('only assistant')]), undefined);
});

test('buildTitlePrompt caps the excerpt', () => {
  const prompt = buildTitlePrompt('x'.repeat(3500));

  assert.equal(prompt.includes('x'.repeat(2000)), true);
  assert.equal(prompt.includes('x'.repeat(2001)), false);
});

test('cleanTitle strips quotes, prefixes, and whitespace', () => {
  assert.equal(cleanTitle('"Herdr sidebar topic"'), 'Herdr sidebar topic');
  assert.equal(cleanTitle('Title: pi session naming'), 'pi session naming');
  assert.equal(cleanTitle('first\nsecond'), 'first');
  assert.equal(cleanTitle('  spaced   out  '), 'spaced out');
});

test('cleanTitle rejects an empty reply', () => {
  assert.equal(cleanTitle('   \n\t '), undefined);
  assert.equal(cleanTitle('""'), undefined);
});

test('cleanTitle caps the title length', () => {
  assert.equal(cleanTitle('w'.repeat(200))?.length, MAX_TITLE_CHARS);
});
