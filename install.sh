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

case "$scope" in
  user) base="$HOME/.copilot" ;;
  workspace)
    [[ -d "$workspace" ]] || { echo "Workspace folder not found: $workspace" >&2; exit 1; }
    base="$(cd "$workspace" && pwd)/.github" ;;
  *) echo "--scope must be 'user' or 'workspace'" >&2; exit 1 ;;
esac
agents_dir="$base/agents"
skills_dir="$base/skills"

sources=()
targets=()
for role in leader senior junior; do
  sources+=("$script_dir/$role/$role.agent.md")
  targets+=("$agents_dir/$role.agent.md")
  for skill in "$script_dir/$role/skills"/*/; do
    [[ -f "${skill}SKILL.md" ]] || continue
    name="$(basename "$skill")"
    sources+=("${skill%/}")
    targets+=("$skills_dir/$name")
  done
done

if [[ $uninstall -eq 1 ]]; then
  for t in "${targets[@]}"; do
    if [[ -e "$t" ]]; then rm -rf "$t"; echo "Removed: $t"; fi
  done
  echo "Uninstall complete."
  exit 0
fi

mkdir -p "$agents_dir" "$skills_dir"
skipped=0
for i in "${!sources[@]}"; do
  s="${sources[$i]}"; t="${targets[$i]}"
  [[ -e "$s" ]] || { echo "Missing source: $s" >&2; exit 1; }
  if [[ -e "$t" ]]; then
    if [[ $force -eq 0 ]]; then
      echo "Exists, skipped (use --force to overwrite): $t" >&2
      skipped=$((skipped + 1))
      continue
    fi
    rm -rf "$t"
  fi
  cp -R "$s" "$t"
  echo "Installed: $t"
done

echo
echo "Done ($scope scope). Agents: $agents_dir  Skills: $skills_dir"
[[ $skipped -gt 0 ]] && echo "$skipped item(s) skipped because they already exist."
echo 'Start a new chat in VS Code (Copilot harness) and pick "leader" from the agent dropdown.'
