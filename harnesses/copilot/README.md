# myagents — GitHub Copilot Harness

Three cooperating custom agents for **GitHub Copilot in VS Code**. A strong
model plans and coordinates the work, and cheaper models do the implementation.

| Agent             | Role | Default models (first available wins) | Reasoning |
|-------------------|------|----------------------------------------|-----------|
| `myagents-leader` | Plans, splits work into packages, delegates them in parallel, reviews and verifies the results. Does not edit source files itself. | `claude-opus-5.5`, `gpt-6.2-sol` | high |
| `myagents-senior` | Implements complex functions and multi-file changes, and handles debugging and root-cause analysis. | `claude-sonnet-5.5`, `gpt-5.3-codex` | medium |
| `myagents-junior` | Writes small, fully specified functions, simple tests, and documentation. | `claude-haiku-5.5`, `gemini-3.8-flash`, `mai-code-2-flash` | low |

```
                              ┌─────────────────┐
   you  ────────────────────▶ │ myagents-leader │  plan · route · review · verify
                              └────────┬────────┘
                   parallel            │  agent / task tool
         ┌───────────────────┬─────────┴─────────┬───────────────────┐
         ▼                   ▼                   ▼                   ▼
┌─────────────────┐ ┌─────────────────┐ ┌─────────────────┐ ┌─────────────────┐
│ myagents-senior │ │ myagents-senior │ │ myagents-junior │ │ myagents-junior │  …spawned on demand
└─────────────────┘ └─────────────────┘ └─────────────────┘ └─────────────────┘
```

## Contents

Shared agent instructions and skills live in `../../src/`, while Copilot-specific
YAML frontmatter and installers live here in `harnesses/copilot/`:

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

harnesses/copilot/
  frontmatter/
    leader.yaml                      # Copilot frontmatter (models, tools, skills)
    senior.yaml
    junior.yaml
  install.ps1                        # installer for Windows (PowerShell)
  install.sh                         # installer for macOS / Linux (bash)
  README.md                          # this file
```

At install time, the installer composes each `myagents-<role>.agent.md` from
`harnesses/copilot/frontmatter/<role>.yaml` + `src/<role>/instructions.md` and
copies the skill folders from `src/<role>/skills/`.

## How it works

1. You select **myagents-leader** and describe a task.
2. `myagents-leader` reads the relevant code and writes a plan of **work packages**.
   Each package lists the files it owns, its dependencies, and a check that
   proves it is done (`orchestration-planning` skill).
3. Each package goes to `myagents-senior` or `myagents-junior` according to the routing rules in
   `src/leader/instructions.md`:
   - **myagents-junior**: about 50 lines or fewer in 1–2 files, fully specified, with no design decisions.
   - **myagents-senior**: anything multi-file, ambiguous, or involving debugging,
     performance, concurrency, or security. Work also goes to `myagents-senior` after a
     `myagents-junior` attempt fails.
4. Packages that don't depend on each other are delegated **in parallel**
   through the `agent` tool. Parallel workers always get **separate files**, so
   their edits don't conflict. Each brief contains everything the worker needs
   (`delegation-brief` skill), because subagents can't see the conversation.
5. Each worker runs on the model set in its own agent file and ends with a
   structured status report.
6. `myagents-leader` checks every result (`work-review` skill) by reviewing the diff
   and running the tests. It can accept the result, send a correction, or
   escalate the package from `myagents-junior` to `myagents-senior`. When everything passes, it
   reports to you.

## Requirements

- VS Code with the GitHub Copilot extension, signed in to a plan that gives
  access to the models you want to use.
- The **Copilot** agent harness (the default). This setup relies on Copilot
  fields such as `skills` and on the native `task` tool for subagents.
  The deprecated **Local** harness ignores `skills`. Local delegation also needs
  extra configuration, so it isn't supported here.

## Installation

Clone the repository, then run the Copilot installer from the repository root
(or from `harnesses/copilot/`).

### Option A: user scope (all your projects), recommended

Installs agents to `~/.copilot/agents` and skills to `~/.copilot/skills`.
These are the user locations for VS Code (Copilot harness), Copilot CLI, and
the Copilot app.

**Windows (PowerShell)**
```powershell
git clone <repo-url> myagents
cd myagents
.\harnesses\copilot\install.ps1
```
If script execution is blocked, run it once with
`powershell -ExecutionPolicy Bypass -File .\harnesses\copilot\install.ps1`.

**macOS / Linux**
```bash
git clone <repo-url> myagents
cd myagents
chmod +x harnesses/copilot/install.sh
./harnesses/copilot/install.sh
```

### Option B: workspace scope (one project, shared through git)

Installs to `<project>/.github/agents` and `<project>/.github/skills`, so
everyone who clones that project gets the agents.

```powershell
.\harnesses\copilot\install.ps1 -Scope Workspace -Workspace C:\code\my-project
```
```bash
./harnesses/copilot/install.sh --scope workspace --workspace ~/code/my-project
```

### Installer options

| PowerShell | bash | Effect |
|------------|------|--------|
| `-Scope User` (default) | `--scope user` | Install to `~/.copilot/...` |
| `-Scope Workspace -Workspace <path>` | `--scope workspace --workspace <path>` | Install to `<path>/.github/...` |
| `-Force` | `--force` | Overwrite existing agents/skills with the same name |
| `-Uninstall` | `--uninstall` | Remove the agents and skills this repo installed |

The installer composes and copies files. After you edit `src/` or
`harnesses/copilot/frontmatter/`, run the installer again with `-Force` /
`--force` to update the installed copies.

### Manual installation

| Source | To (user scope) | To (workspace scope) |
|--------|-----------------|----------------------|
| `harnesses/copilot/frontmatter/<role>.yaml` + `src/<role>/instructions.md` concatenated as `myagents-<role>.agent.md` | `~/.copilot/agents/` | `<project>/.github/agents/` |
| every folder in `src/*/skills/` | `~/.copilot/skills/` | `<project>/.github/skills/` |

Skill folders must stay intact, and each folder name must match the `name` in
its `SKILL.md`.

### Verify the installation

1. Restart VS Code, or run **Developer: Reload Window**.
2. Run **Chat: Open Customizations**. Under **Agents**, check that `myagents-leader`,
   `myagents-senior`, and `myagents-junior` are listed without errors. Under **Skills**, check
   for the seven skills.
3. Open the Chat view, select the **Copilot** harness, and pick **myagents-leader** from
   the agent dropdown. The model picker should switch to `myagents-leader`'s model.

## Usage

Select **myagents-leader** and describe the outcome you want. For example:

```
Add CSV export to the reports module. The export must handle 100k rows
without loading everything into memory, include unit tests, and document
the new endpoint in docs/api.md.
```

A typical run looks like this. `myagents-senior` designs and implements the streaming
export. Once the interface exists, `myagents-junior` instances write the endpoint docs
and simple tests in parallel. `myagents-leader` then runs the test suite and
summarises the result.

Tips:
- Say what "done" means, such as the tests that must pass or the files to
  update. `myagents-leader` uses it to write acceptance criteria.
- To use a specialist directly, select `myagents-senior` or `myagents-junior` in the dropdown.
  You can also tell `myagents-leader` "use a myagents-senior subagent to investigate X".
- To make sure delegation happened, expand the subagent entries in chat.
  Turn on `chat.subagents.showCreditUsage` to see what each subagent costs.

## Customisation

### Models

Each agent's Copilot frontmatter lives in `harnesses/copilot/frontmatter/<role>.yaml`:

```yaml
model: ['claude-sonnet-5.5', 'gpt-5.3-codex']   # ordered preference, first available is used
reasoning-effort: medium
```

- Model IDs and availability depend on your Copilot plan and VS Code version.
  To list valid IDs, open an installed `.agent.md` file in VS Code and trigger
  completion (`Ctrl+Space`) on the `model` value. Hover over a model to check
  whether it's available.
- `model-policy: required` blocks other models for an agent you select in chat.
  The default, `preferred`, lets you switch models manually.
- The leader is told **not** to override worker models, so each tier runs on
  the model in its own agent file.

### Routing thresholds

Edit the **Routing rules** section of `src/leader/instructions.md`, such as the
~50-line limit for junior work. Keep the matching table in
`src/leader/skills/orchestration-planning/SKILL.md` consistent.

### Tools

Defined in `harnesses/copilot/frontmatter/<role>.yaml`:

| Agent | Tools | Why |
|-------|-------|-----|
| `myagents-leader` | `agent, read, search, execute, web, todo` | Delegates, investigates, and runs verification. No `edit`, so it delegates changes instead of making them. |
| `myagents-senior` | `read, search, edit, execute, web, todo` | Full implementation and debugging toolset. |
| `myagents-junior` | `read, search, edit, execute` | Minimal toolset for small changes. |

Add MCP tools with `<server name>/*`, for example `github/*`.

### Hide workers from the dropdown

To make `myagents-senior` and `myagents-junior` available only as subagents, add
`user-invocable: false` to `harnesses/copilot/frontmatter/senior.yaml` and
`harnesses/copilot/frontmatter/junior.yaml`.

### Add skills

Create `src/<role>/skills/<skill-name>/SKILL.md`. The `name` field must match
the folder name and use only lowercase letters, digits, and hyphens. Add the
skill name to the agent's `skills:` list in
`harnesses/copilot/frontmatter/<role>.yaml`, then reinstall with `-Force`.
Skill names share one namespace across all three roles, so keep them unique.

## Troubleshooting

| Symptom | Check |
|---------|-------|
| Agent missing from the dropdown | Is the **Copilot** harness selected? Is the file in `~/.copilot/agents` or `.github/agents`? Run **Chat: Open Customizations** to look for frontmatter errors, then reload the window. |
| "No available model" or the wrong model | The IDs in `model:` may not be available on your plan. Replace them with IDs from editor completion. |
| Leader does the work itself | Check that `myagents-leader` is selected and its `tools` include `agent`. Ask it explicitly: "delegate this to myagents-senior/myagents-junior subagents". |
| Parallel workers overwrite each other | Briefs must list disjoint owned files. Tell `myagents-leader` to re-plan with strict file ownership. |
| Skills not applied | The folder name must equal the skill `name`. Skills must be in `~/.copilot/skills` or `.github/skills`. Start a new chat after installing. |
| Costs higher than expected | Every subagent makes its own model requests. Small tasks are cheaper if you give them straight to `myagents-junior`. |

## Uninstall

```powershell
.\harnesses\copilot\install.ps1 -Uninstall                     # or: -Scope Workspace -Workspace <path> -Uninstall
```
```bash
./harnesses/copilot/install.sh --uninstall                     # or: --scope workspace --workspace <path> --uninstall
```

Uninstall also removes any legacy `leader.agent.md`, `senior.agent.md`, and `junior.agent.md` files left by older installs.

## References

- [Custom agents in VS Code](https://code.visualstudio.com/docs/agent-customization/custom-agents)
- [Custom agent file reference](https://code.visualstudio.com/docs/agents/reference/custom-agent-file-reference)
- [Subagents in VS Code](https://code.visualstudio.com/docs/agents/run/subagents)
- [Agent Skills in VS Code](https://code.visualstudio.com/docs/agent-customization/agent-skills)
- [GitHub custom agents configuration](https://docs.github.com/en/copilot/reference/custom-agents-configuration)
