---
name: complex-implementation
description: Procedure for implementing complex functions, modules, and multi-file changes safely - understand, design, implement incrementally, test, and verify. Use for non-trivial implementation or refactoring work.
user-invocable: false
---
# Complex implementation

## 1. Understand
- Read the brief, the files it references, and the callers/callees of the code
  you will change.
- Identify the project's build/test/lint commands and the existing test style.
- List the invariants you must preserve (public APIs, data formats, behaviour).

## 2. Design (briefly)
- Choose the smallest design that satisfies the requirements and fits existing
  abstractions. Prefer extending existing patterns over inventing new ones.
- Decide on error handling, edge cases, and how the change will be tested.
- If you discover the brief's assumptions are wrong, state it in the report.

## 3. Implement incrementally
- Make changes in small, compilable steps; build or run tests after each
  meaningful step.
- Keep functions focused; avoid speculative generality.
- Only comment code that needs clarification.

## 4. Test
- Add focused tests for the new behaviour and its edge cases in existing test
  files where possible. Tests should fail without your change.
- Run the narrowest relevant test command first, then the wider suite for the
  affected module.

## 5. Verify and report
- Re-read your full diff. Remove debug output and unrelated changes.
- Report changed files, commands run with results, assumptions, and risks.
