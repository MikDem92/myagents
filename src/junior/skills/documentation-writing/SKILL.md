---
name: documentation-writing
description: Write or update documentation - README sections, usage guides, docstrings/comments, and changelog entries - accurately and in the project's existing style. Use for documentation tasks.
user-invocable: false
---
# Documentation writing

## Principles
- **Accurate** – Describe only what the code actually does. Read the code; do
  not invent options, flags, or behaviour.
- **Consistent** – Match the existing tone, heading levels, formatting, and
  docstring format (e.g. JSDoc, Google/NumPy docstrings, XML doc comments).
- **Task-oriented** – Lead with what the reader wants to do; show a minimal,
  runnable example.
- **Concise** – Short sentences, no marketing language, no filler.

## By type
- **README / guides**: purpose → prerequisites → install → usage example →
  configuration → troubleshooting. Use real commands and paths.
- **Docstrings**: one-line summary, parameters, return value, raised errors,
  and a short example if the usage is not obvious.
- **Changelog**: follow the existing format (e.g. Keep a Changelog); group
  under Added / Changed / Fixed / Removed.

## Before finishing
- Verify every command, path, and code sample against the repository.
- Check that Markdown renders correctly (headings, lists, closed code fences).
- Do not change code while documenting it; report suspected bugs instead.
