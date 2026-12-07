---
name: work-review
description: Review and integrate results returned by myagents-senior and myagents-junior subagents - check scope, correctness, conventions, and run verification. Use when the leader receives a worker's report.
user-invocable: false
---
# Work review

Treat every worker report as a claim to verify, not a fact.

## Checklist
1. **Status** – `done`, `partial`, or `blocked`? Re-plan on `blocked`.
2. **Scope** – Inspect the changed files (`git diff --stat`, `git diff <file>`).
   Were only owned files touched? Revert or re-assign out-of-scope edits.
3. **Correctness** – Read the diff against the brief's requirements and
   acceptance criteria. Check edge cases and error handling.
4. **Conventions** – Matches surrounding code style, naming, and test patterns.
5. **Verification** – Run the acceptance commands yourself. Once all parallel
   packages of a batch are integrated, run the wider build/test suite to catch
   interaction bugs.

## Outcomes
- **Accept** – mark the package as done; start newly unblocked packages.
- **Correct** – send a correction brief to the same tier (quote the failing
  criterion and actual output).
- **Escalate** – after one failed `myagents-junior` attempt, or when the issue needs
  diagnosis, hand the package to `myagents-senior` with everything learned so far.
- **Stop** – after two failed correction rounds on the same package, report to
  the user with findings and options.

## Final report to the user
- What changed (files and purpose).
- How it was verified (commands and results).
- Anything not verified, assumptions made, and suggested follow-ups.
