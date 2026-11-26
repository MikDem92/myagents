---
name: root-cause-analysis
description: Systematic debugging and root-cause analysis - reproduce, isolate, form and test hypotheses, fix the cause, and add a regression test. Use for bugs, failing or flaky tests, crashes, and unexplained behaviour.
user-invocable: false
---
# Root-cause analysis

## 1. Reproduce
- Get a reliable reproduction: a failing test, command, or minimal script.
- Capture the exact error, stack trace, inputs, and environment.
- If you cannot reproduce it, report what you tried and what evidence is missing.

## 2. Isolate
- Narrow the failing surface: smallest input, single test, single module.
- Use `git log` / `git diff` / `git bisect` to find when it started, if relevant.
- Add temporary logging or use a debugger rather than guessing.

## 3. Hypothesise and test
- Write down 1–3 concrete hypotheses ("X is null because Y runs before Z").
- Design a check that can falsify each one; run it; keep only what the evidence
  supports. Repeat until one cause explains **all** observed symptoms.

## 4. Fix the cause
- Fix the underlying cause, not the symptom (no blanket try/catch, sleeps, or
  disabled tests).
- Check for the same defect pattern elsewhere and mention it in the report.

## 5. Prevent regression
- Add a test that fails before the fix and passes after.
- Remove temporary logging and debug code.
- Run the relevant test suite.

## Report
- **Symptom**, **root cause** (one or two sentences, with file:line),
  **fix**, **regression test**, **verification**, and **other affected places**.
