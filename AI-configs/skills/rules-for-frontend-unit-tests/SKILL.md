---
name: rules-for-frontend-unit-tests
description:
  Detects Jest or Vitest and applies the user's frontend test conventions. Use
  before writing, running, or suggesting unit tests, in files or in chat.
---

# Unit Test Protocol

Project rules override these. Apply these where the project is silent.

## Framework Detection

Never assume Jest or Vitest. Detect first:

- Check imports in test files
- Check config: `vitest.config.*`, `jest.config.*`
- Check `package.json` dependencies (workspace-specific in monorepos)
- Search test scripts in `package.json`

## Running Tests

Use the project's package manager from the closest workspace. Run relevant tests
only unless explicitly requested. Run once, not in watch mode (Vitest watches by
default; use `vitest run` or the project's equivalent):

```bash
<pm> run test path/to/file.test.ts
```

For all tests, use the `test` script in the closest `package.json`.

## What Not To Write

Never write a test that:

- Is tautological: its assertion restates the setup, so no code change can fail
  it
- Only claims what a type checker or linter already decides for a value the test
  itself constructs: a type, an import path, a non-null value
- Asserts internal structure a behavior-preserving refactor changes: call order,
  call counts, class names, private calls, or exact error text not part of the
  contract
- Uses a mock whose shape, arguments, defaults, or error modes the real boundary
  never produces, or a stub that returns the value the code under test should
  produce

These pass, cost runtime, and make the suite harder for an agent to read. A test
must name the production change that would break it. When no such change exists,
never add the case. Delete a test you just wrote this way; report a pre-existing
one and delete it only when asked.

## Workflow

Write the test, run it, and read the failure. Fix the code or the test, then run
it again until it passes.

A mock of the boundary under test must assert the arguments it receives. A mock
that ignores its arguments proves nothing about the call. Keep the mock's shape
and error modes equal to the real boundary, so the test still models reality.

An interaction assertion is required when the interaction is the behavior: the
arguments a boundary receives, and the order two observable effects must keep.
Assert what a user observes: role, accessible name, text, value, emitted events.
