# myagents — Google Antigravity Harness

Three cooperating custom agents packaged as a single **Antigravity plugin**
(`myagents`), so you can enable, disable, or uninstall all three agents and
their seven skills as one unit.

| Agent | Role | Model tier | Entrypoint / Subagent |
|-------|------|------------|-----------------------|
| `myagents-leader` | Plans, splits work into packages, delegates them in parallel, reviews and verifies the results. Does not edit source files itself. | `pro` | `mainAgent: true`, `subagent: false` |
| `myagents-senior` | Implements complex functions and multi-file changes, and handles debugging and root-cause analysis. | `pro` | `mainAgent: true`, `subagent: true` |
| `myagents-junior` | Writes small, fully specified functions, simple tests, and documentation. | `flash` | `mainAgent: true`, `subagent: true` |

## Contents

Shared agent instructions and skills live in `../../src/`, while Antigravity
plugin metadata, frontmatter, and installers live in `harnesses/antigravity/`:

```
src/
  leader/
    instructions.md                  # shared leader prompt body
    skills/
      orchestration-planning/SKILL.md
      delegation-brief/SKILL.md
      work-review/SKILL.md
  senior/
    instructions.md                  # shared senior prompt body
    skills/
      complex-implementation/SKILL.md
      root-cause-analysis/SKILL.md
  junior/
    instructions.md                  # shared junior prompt body
    skills/
      small-implementation/SKILL.md
      documentation-writing/SKILL.md

harnesses/antigravity/
  plugin.json                        # Antigravity plugin manifest
  frontmatter/
    leader.yaml                      # Antigravity frontmatter (tier, tools, flags)
    senior.yaml
    junior.yaml
  install.ps1                        # installer for Windows (PowerShell)
  install.sh                         # installer for macOS / Linux (bash)
  README.md                          # this file
```

At install time, the installer builds a self-contained plugin folder:

```
<plugin-root>/myagents/
  plugin.json
  agents/
    myagents-leader.md
    myagents-senior.md
    myagents-junior.md
  skills/
    orchestration-planning/SKILL.md
    delegation-brief/SKILL.md
    work-review/SKILL.md
    complex-implementation/SKILL.md
    root-cause-analysis/SKILL.md
    small-implementation/SKILL.md
    documentation-writing/SKILL.md
```

## Requirements

- **Google Antigravity** (IDE, App, or `agy` CLI).

## Installation

Clone the repository, then run the Antigravity installer from the repository
root (or from `harnesses/antigravity/`).

### Option A: user scope (all your projects), recommended

Installs the plugin to `~/.gemini/config/plugins/myagents`.

**Windows (PowerShell)**
```powershell
git clone <repo-url> myagents
cd myagents
.\harnesses\antigravity\install.ps1
```
If script execution is blocked, run it once with
`powershell -ExecutionPolicy Bypass -File .\harnesses\antigravity\install.ps1`.

**macOS / Linux**
```bash
git clone <repo-url> myagents
cd myagents
chmod +x harnesses/antigravity/install.sh
./harnesses/antigravity/install.sh
```

### Option B: workspace scope (one project, shared through git)

Installs the plugin to `<project>/.agents/plugins/myagents`, so everyone who
opens that repository gets the plugin automatically.

```powershell
.\harnesses\antigravity\install.ps1 -Scope Workspace -Workspace C:\code\my-project
```
```bash
./harnesses/antigravity/install.sh --scope workspace --workspace ~/code/my-project
```

### Installer options

| PowerShell | bash | Effect |
|------------|------|--------|
| `-Scope User` (default) | `--scope user` | Install to `~/.gemini/config/plugins/myagents` |
| `-Scope Workspace -Workspace <path>` | `--scope workspace --workspace <path>` | Install to `<path>/.agents/plugins/myagents` |
| `-Force` | `--force` | Overwrite an existing `myagents` plugin |
| `-Uninstall` | `--uninstall` | Remove the installed `myagents` plugin |

The installer composes and copies files. After you edit `src/` or
`harnesses/antigravity/frontmatter/`, run the installer again with `-Force` /
`--force` to update the installed plugin.

## Usage

- **Antigravity CLI:** launch the orchestrator directly with:
  ```bash
  agy --agent myagents-leader
  ```
- **Antigravity UI / Customizations:** open the Customizations page to view,
  enable, or disable the **MyAgents (Leader / Senior / Junior)** (`myagents`)
  plugin.

## Customisation

### Model tiers

Each agent's Antigravity frontmatter lives in
`harnesses/antigravity/frontmatter/<role>.yaml`:

```yaml
model: pro       # pro | flash | inherit
```

- `myagents-leader` and `myagents-senior` default to `pro`.
- `myagents-junior` defaults to `flash`.
- Set `model: inherit` on workers if you want them to follow the active parent
  model instead.

### Tools

Defined in `harnesses/antigravity/frontmatter/<role>.yaml`:

| Agent | Tools | Why |
|-------|-------|-----|
| `myagents-leader` | `read_file`, `run_command`, `manage_task`, `search_web`, `invoke_subagent`, `send_message`, `manage_subagents`, `update_steps` | Delegates via `invoke_subagent`, inspects code, and runs verification. Omits `edit_file` and `write_file` so it delegates edits. |
| `myagents-senior` | `read_file`, `edit_file`, `write_file`, `run_command`, `manage_task`, `search_web` | Full implementation, debugging, and web lookup toolset. |
| `myagents-junior` | `read_file`, `edit_file`, `write_file`, `run_command`, `manage_task` | Focused implementation and documentation toolset. |

### Hide workers from top-level selection

To allow `myagents-senior` and `myagents-junior` to be invoked only as subagents by `myagents-leader` (and
not as standalone main agents), set `mainAgent: false` in
`harnesses/antigravity/frontmatter/senior.yaml` and
`harnesses/antigravity/frontmatter/junior.yaml`, then reinstall with `-Force`.

### Routing thresholds and skills

- Edit routing rules in `src/leader/instructions.md` and keep
  `src/leader/skills/orchestration-planning/SKILL.md` aligned.
- Add new skills under `src/<role>/skills/<skill-name>/SKILL.md`, list the skill
  name in `harnesses/antigravity/frontmatter/<role>.yaml`, and reinstall with
  `-Force`.

## Uninstall

```powershell
.\harnesses\antigravity\install.ps1 -Uninstall               # or: -Scope Workspace -Workspace <path> -Uninstall
```
```bash
./harnesses/antigravity/install.sh --uninstall               # or: --scope workspace --workspace <path> --uninstall
```
