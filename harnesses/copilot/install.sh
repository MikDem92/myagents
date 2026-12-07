#!/usr/bin/env bash
# Installs (or uninstalls) the leader/senior/junior Copilot agents and their skills.
#
# Usage:
#   ./install.sh                                  # user scope (~/.copilot)
#   ./install.sh --scope workspace --workspace ~/code/my-project
#   ./install.sh --force                          # overwrite existing files
#   ./install.sh --uninstall                      # remove installed files
set -euo pipefail

scope="user"
workspace="$(pwd)"
force=0
uninstall=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --scope) scope="$2"; shift 2 ;;
    --workspace) workspace="$2"; shift 2 ;;
    --force) force=1; shift ;;
    --uninstall) uninstall=1; shift ;;
    -h|--help) sed -n '2,9p' "$0"; exit 0 ;;
    *) echo "Unknown option: $1" >&2; exit 1 ;;
  esac
done

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$(cd "$script_dir/../.." && pwd)"
src_dir="$repo_root/src"
fm_dir="$script_dir/frontmatter"

case "$scope" in
  user) base="$HOME/.copilot" ;;
  workspace)
    [[ -d "$workspace" ]] || { echo "Workspace folder not found: $workspace" >&2; exit 1; }
    base="$(cd "$workspace" && pwd)/.github" ;;
  *) echo "--scope must be 'user' or 'workspace'" >&2; exit 1 ;;
esac
agents_dir="$base/agents"
skills_dir="$base/skills"

kinds=()
frontmatters=()
instructions=()
sources=()
targets=()
for role in leader senior junior; do
  kinds+=("agent")
  frontmatters+=("$fm_dir/$role.yaml")
  instructions+=("$src_dir/$role/instructions.md")
  sources+=("")
  targets+=("$agents_dir/myagents-$role.agent.md")

  for skill in "$src_dir/$role/skills"/*/; do
    [[ -f "${skill}SKILL.md" ]] || continue
    name="$(basename "$skill")"
    kinds+=("skill")
    frontmatters+=("")
    instructions+=("")
    sources+=("${skill%/}")
    targets+=("$skills_dir/$name")
  done
done

if [[ $uninstall -eq 1 ]]; then
  for t in "${targets[@]}"; do
    if [[ -e "$t" ]]; then rm -rf "$t"; echo "Removed: $t"; fi
  done
  for role in leader senior junior; do
    legacy_target="$agents_dir/$role.agent.md"
    if [[ -e "$legacy_target" ]]; then
      rm -rf "$legacy_target"
      echo "Removed legacy agent: $legacy_target"
    fi
  done
  echo "Uninstall complete."
  exit 0
fi

for i in "${!targets[@]}"; do
  if [[ "${kinds[$i]}" == "agent" ]]; then
    [[ -f "${frontmatters[$i]}" ]] || { echo "Missing frontmatter source: ${frontmatters[$i]}" >&2; exit 1; }
    [[ -f "${instructions[$i]}" ]] || { echo "Missing instructions source: ${instructions[$i]}" >&2; exit 1; }
  else
    [[ -e "${sources[$i]}" ]] || { echo "Missing source: ${sources[$i]}" >&2; exit 1; }
  fi
done

mkdir -p "$agents_dir" "$skills_dir"
skipped=0
for i in "${!targets[@]}"; do
  t="${targets[$i]}"
  if [[ -e "$t" ]]; then
    if [[ $force -eq 0 ]]; then
      echo "Exists, skipped (use --force to overwrite): $t" >&2
      skipped=$((skipped + 1))
      continue
    fi
    rm -rf "$t"
  fi
  if [[ "${kinds[$i]}" == "agent" ]]; then
    {
      awk 'NF{last=NR} {lines[NR]=$0} END{for(i=1;i<=last;i++) print lines[i]}' "${frontmatters[$i]}"
      awk 'NF{seen=1} seen{print}' "${instructions[$i]}"
    } > "$t"
  else
    cp -R "${sources[$i]}" "$t"
  fi
  echo "Installed: $t"
done

for role in leader senior junior; do
  legacy_target="$agents_dir/$role.agent.md"
  if [[ -e "$legacy_target" ]]; then
    echo "Warning: Legacy agent file found: $legacy_target (from an older install). Run with --uninstall to remove it, or delete it manually." >&2
  fi
done

echo
echo "Done ($scope scope). Agents: $agents_dir  Skills: $skills_dir"
[[ $skipped -gt 0 ]] && echo "$skipped item(s) skipped because they already exist."
echo 'Start a new chat in VS Code (Copilot harness) and pick "myagents-leader" from the agent dropdown.'
