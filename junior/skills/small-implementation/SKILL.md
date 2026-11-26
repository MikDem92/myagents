---
name: small-implementation
description: Checklist for implementing a small, fully specified function or change (up to about 50 lines in 1-2 files) and its simple tests. Use for easy, well-scoped coding tasks.
user-invocable: false
---
# Small implementation

1. **Read** the target file and one or two similar functions to copy their style
   (naming, error handling, imports, docstrings).
2. **Confirm the spec** – signature, inputs, outputs, edge cases, and target
   location are all in the brief. If anything is missing, report `blocked`.
3. **Implement** exactly the requested change. No unrelated edits.
4. **Test** – if the brief asks for tests, add them next to existing tests for
   that module, covering the normal case and each listed edge case.
5. **Check** – run the command given in the brief. If it fails and the fix is
   not obvious after one attempt, report `blocked` with the error output.
6. **Review** your diff once: no debug output, no stray formatting changes.
7. **Report** changed files and the check result.
