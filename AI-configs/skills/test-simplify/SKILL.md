---
name: test-simplify
description: >
  Simplify and reduce tests while preserving coverage. Use when the user asks to
  simplify, deduplicate, reduce, or clean up test files using techniques such as
  equivalence class partitioning, decision tables, or pairwise testing.
---

# Test simplify

Use a separate code-simplifier subagent when available.

If the current agent runtime lacks named subagents, use the available generic
subagent mechanism and pass the constraints below verbatim.

## Dispatch

Pass file paths and these instructions to the subagent:

- Analyze each test case before editing
- Delete tests that cannot fail: tautological assertions that restate the setup,
  snapshots that miss logic, swallowed failures
- Delete tests whose only claim a linter or type check already decides, for a
  value the test itself constructs: a type, an import path
- Rewrite a structure assertion as the behavior it stands for, or delete the
  test when none exists. Exact call order, private calls, and class names break
  on refactors that change no behavior
- Compare every mock with the real boundary and repair its shape, arguments,
  defaults, and error modes; delete the test when it then proves nothing
- Use decision tables for complex scenarios
- Use pairwise testing for parameter combinations when useful
- Use equivalence class partitioning to minimize cases while preserving coverage
- Remove redundant tests that do not add coverage
- Group similar tests to reduce duplication
- Keep tests validating existing behavior and requirements
- Choose the right technique for the scenario
- Do not force every technique into every test file
- Do not add comments explaining simplification rationale
- Do not add tables or verbose explanations to the test code
- Deliver clean test code, not an explanatory report

## Constraints

- Preserve behavior under test
- Preserve meaningful edge-case coverage
- Prefer fewer clearer tests over dense clever parameterization
- Simplification deletes and merges. Never add a test for a case the suite
  already covers
- Do not execute simplification in current context when subagents are available
