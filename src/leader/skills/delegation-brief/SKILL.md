---
name: delegation-brief
description: Write a self-contained task brief for a myagents-senior or myagents-junior subagent, including scope, owned files, constraints, acceptance criteria, and report format. Use every time the leader delegates a work package.
user-invocable: false
---
# Delegation brief

Subagents start with **no knowledge of the conversation**. Everything they need
must be in the brief. Short and precise beats long and vague.

## Template
```
## Task
<One or two sentences describing the outcome.>

## Context
- Project: <language/framework, relevant module>
- Relevant files to read first: <paths, with a note on why>
- Related decisions already made: <e.g. "use the existing Result<T> type">

## Scope
- You own (may create/edit): <explicit file list>
- Do NOT edit: <files owned by parallel workers, public APIs, etc.>

## Requirements
1. <Concrete requirement, e.g. function signature, behaviour, edge cases>
2. ...

## Acceptance criteria
- <Observable check, e.g. "`npm test -- date.spec.ts` passes">
- <e.g. "Returns null for empty input">

## Report
Finish with the status report defined in your agent instructions.
```

## Tips
- **Junior briefs** must be fully specified: exact file, function signature,
  inputs/outputs, edge cases, an example, and the check command. If you can't
  specify it that precisely, route to `myagents-senior`.
- **Senior briefs** may state the goal and constraints and leave design to the
  worker, but must include known symptoms, reproduction steps, logs, and what
  has already been tried for debugging tasks.
- Paste short, critical snippets (error messages, interfaces) rather than
  asking the worker to rediscover them.
- **Correction briefs** quote the failed acceptance criterion and the actual
  output, and say exactly what must change.
