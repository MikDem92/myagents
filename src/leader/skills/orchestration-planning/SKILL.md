---
name: orchestration-planning
description: Break a software task into dependency-ordered work packages, route each to the senior or junior agent, and schedule independent packages in parallel. Use when the leader plans or re-plans multi-step work.
user-invocable: false
---
# Orchestration planning

## 1. Gather just enough context
- Locate the entry points, modules, and tests affected by the request.
- Find the project's build/test/lint commands (README, package manifests, CI config).
- Note conventions workers must follow (language version, frameworks, style).

## 2. Define work packages
Each package must be:
- **Outcome-based** – "Add `parseDate()` to `src/utils/date.ts` with tests", not "work on dates".
- **Owned** – an explicit list of files the worker may create or edit.
- **Verifiable** – a command or observable check that proves it is done.
- **Right-sized** – one worker, one coherent change. Split anything that mixes
  hard design with routine follow-up (design → `senior`, follow-ups → `junior`).

## 3. Order and parallelise
1. Contracts first: shared types, interfaces, schemas, API signatures.
2. Implementations that depend on those contracts – in parallel when their
   owned files are disjoint.
3. Tests, docs, and examples – usually `junior`, in parallel.
4. Final integration and verification – leader.

Record packages in the todo list with their dependencies. A package is ready
when all its dependencies are done; launch every ready package in one batch.

## 4. Route
| Signal | Route |
|--------|-------|
| Unknown cause, failing/flaky tests, performance, concurrency, security | `senior` |
| New abstraction, multi-file change, migration, non-trivial algorithm | `senior` |
| ≤ ~50 lines, 1–2 files, fully specified, no design decisions | `junior` |
| Docs, docstrings, changelog, simple tests for existing code | `junior` |
| Junior already failed once on it | `senior` |

## 5. Plan template
```
Goal: <one sentence>
Verification: <commands that must pass at the end>
Packages:
  P1 [senior] <title> – owns: <files> – depends: –
  P2 [junior] <title> – owns: <files> – depends: P1
  P3 [junior] <title> – owns: <files> – depends: P1   (parallel with P2)
Risks / open questions: <bullets>
```

Re-plan whenever a worker reports `blocked` or results invalidate an assumption.
