# myagents

Three cooperating engineering agents (`myagents-leader`, `myagents-senior`,
`myagents-junior`) and seven shared skills, authored once in `src/` and
installed into each supported AI coding harness via `harnesses/`.

```
                              ┌─────────────────┐
   you  ────────────────────▶ │ myagents-leader │  plan · route · review · verify
                              └────────┬────────┘
                   parallel            │  subagent delegation
         ┌───────────────────┬─────────┴─────────┬───────────────────┐
         ▼                   ▼                   ▼                   ▼
┌─────────────────┐ ┌─────────────────┐ ┌─────────────────┐ ┌─────────────────┐
│ myagents-senior │ │ myagents-senior │ │ myagents-junior │ │ myagents-junior │  …spawned on demand
└─────────────────┘ └─────────────────┘ └─────────────────┘ └─────────────────┘
```

| Agent | Role |
|-------|------|
| `myagents-leader` | Plans, splits work into packages, delegates independent packages in parallel, reviews diffs, and runs verification. Does not edit source files itself. |
| `myagents-senior` | Implements complex functions and multi-file changes, and handles debugging and root-cause analysis. |
| `myagents-junior` | Writes small, fully specified functions, simple tests, and documentation. |

## Architecture

Agent instructions and skills are tool-agnostic and live in `src/`, while each
harness supplies only its own YAML frontmatter, manifests, and installers:

```text
myagents/
├── src/                               # Single source of truth (harness-agnostic)
│   ├── leader/
│   │   ├── instructions.md
│   │   └── skills/
│   │       ├── orchestration-planning/SKILL.md
│   │       ├── delegation-brief/SKILL.md
│   │       └── work-review/SKILL.md
│   ├── senior/
│   │   ├── instructions.md
│   │   └── skills/
│   │       ├── complex-implementation/SKILL.md
│   │       └── root-cause-analysis/SKILL.md
│   └── junior/
│       ├── instructions.md
│       └── skills/
│           ├── small-implementation/SKILL.md
│           └── documentation-writing/SKILL.md
└── harnesses/                         # Per-harness frontmatter + installers
    ├── copilot/
    │   ├── frontmatter/{leader,senior,junior}.yaml
    │   ├── install.ps1
    │   ├── install.sh
    │   └── README.md
    └── antigravity/
        ├── plugin.json
        ├── frontmatter/{leader,senior,junior}.yaml
        ├── install.ps1
        ├── install.sh
        └── README.md
```

At install time, each harness installer composes its `frontmatter/<role>.yaml`
with `src/<role>/instructions.md` into the native agent file format and copies
the shared `SKILL.md` folders into the harness's discovery location.

## Supported Harnesses

| Harness | Target Format | User Install Path | Guide |
|---------|---------------|-------------------|-------|
| **GitHub Copilot (VS Code)** | `myagents-<role>.agent.md` + `skills/` | `~/.copilot/{agents,skills}` | [harnesses/copilot/README.md](harnesses/copilot/README.md) |
| **Google Antigravity** | `myagents` plugin (`plugin.json`, `agents/myagents-<role>.md`, `skills/`) | `~/.gemini/config/plugins/myagents` | [harnesses/antigravity/README.md](harnesses/antigravity/README.md) |

### Quick Install

**GitHub Copilot (VS Code)**
```powershell
.\harnesses\copilot\install.ps1
```
```bash
./harnesses/copilot/install.sh
```

**Google Antigravity**
```powershell
.\harnesses\antigravity\install.ps1
```
```bash
./harnesses/antigravity/install.sh
```

Both installers support `-Scope Workspace -Workspace <path>` (PowerShell) and
`--scope workspace --workspace <path>` (bash), as well as `-Force` / `--force`
and `-Uninstall` / `--uninstall`. See each harness README for full details.

## Adding a New Harness

1. Create `harnesses/<name>/frontmatter/{leader,senior,junior}.yaml` with that
   harness's native frontmatter (`model`, `tools`, `skills`, scoping flags).
2. Add `install.ps1`, `install.sh`, and `README.md` in `harnesses/<name>/` that
   compose `frontmatter/<role>.yaml` with `../../src/<role>/instructions.md` and
   copy `../../src/*/skills/*` into the harness's target paths.
