#!/usr/bin/env bash
# Installs (or uninstalls) the myagents Antigravity plugin (leader/senior/junior agents and skills).
#
# Usage:
#   ./install.sh                                  # user scope (~/.gemini/config/plugins/myagents)
#   ./install.sh --scope workspace --workspace ~/code/my-project
#   ./install.sh --force                          # overwrite existing plugin
#   ./install.sh --uninstall                      # remove installed plugin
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
manifest_src="$script_dir/plugin.json"

case "$scope" in
  user) plugin_dir="$HOME/.gemini/config/plugins/myagents" ;;
  workspace)
    [[ -d "$workspace" ]] || { echo "Workspace folder not found: $workspace" >&2; exit 1; }
    plugin_dir="$(cd "$workspace" && pwd)/.agents/plugins/myagents" ;;
  *) echo "--scope must be 'user' or 'workspace'" >&2; exit 1 ;;
esac

if [[ $uninstall -eq 1 ]]; then
  if [[ -e "$plugin_dir" ]]; then
    rm -rf "$plugin_dir"
    echo "Removed plugin: $plugin_dir"
  else
    echo "Nothing to remove: $plugin_dir"
  fi
  echo "Uninstall complete."
  exit 0
fi

[[ -f "$manifest_src" ]] || { echo "Missing plugin manifest: $manifest_src" >&2; exit 1; }

roles=(leader senior junior)
for role in "${roles[@]}"; do
  [[ -f "$fm_dir/$role.yaml" ]] || { echo "Missing frontmatter source: $fm_dir/$role.yaml" >&2; exit 1; }
  [[ -f "$src_dir/$role/instructions.md" ]] || { echo "Missing instructions source: $src_dir/$role/instructions.md" >&2; exit 1; }
done

if [[ -e "$plugin_dir" ]]; then
  if [[ $force -eq 0 ]]; then
    echo "Exists, skipped (use --force to overwrite): $plugin_dir" >&2
    exit 0
  fi
  rm -rf "$plugin_dir"
fi

agents_dir="$plugin_dir/agents"
skills_dir="$plugin_dir/skills"
mkdir -p "$agents_dir" "$skills_dir"

cp "$manifest_src" "$plugin_dir/plugin.json"
echo "Installed manifest: $plugin_dir/plugin.json"

for role in "${roles[@]}"; do
  target="$agents_dir/myagents-$role.md"
  {
    awk 'NF{last=NR} {lines[NR]=$0} END{for(i=1;i<=last;i++) print lines[i]}' "$fm_dir/$role.yaml"
    awk 'NF{seen=1} seen{print}' "$src_dir/$role/instructions.md"
  } > "$target"
  echo "Installed agent: $target"

  for skill in "$src_dir/$role/skills"/*/; do
    [[ -f "${skill}SKILL.md" ]] || continue
    name="$(basename "$skill")"
    cp -R "${skill%/}" "$skills_dir/$name"
    echo "Installed skill: $skills_dir/$name"
  done
done

echo
echo "Done ($scope scope). Plugin installed at: $plugin_dir"
echo 'Launch with "agy --agent myagents-leader" or manage the "myagents" plugin in Antigravity Customizations.'
