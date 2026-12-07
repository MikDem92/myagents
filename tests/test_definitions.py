"""Schema, content, and encoding checks for src/ and harnesses/."""

from __future__ import annotations

import json
from pathlib import Path
import re
import unittest

REPO_ROOT = Path(__file__).resolve().parent.parent
SRC_DIR = REPO_ROOT / "src"
HARNESSES_DIR = REPO_ROOT / "harnesses"
ROLES = ("leader", "senior", "junior")
UTF8_BOM = b"\xef\xbb\xbf"
ALLOWED_PLUGIN_KEYS = {
    "name",
    "displayName",
    "version",
    "description",
    "logo",
    "suggestedPrompts",
    "author",
    "homepage",
    "repository",
    "disabled",
}


def _strip_quotes(value: str) -> str:
    if len(value) >= 2 and value[0] == value[-1] and value[0] in ("'", '"'):
        return value[1:-1]
    return value


def _parse_yaml_scalar_or_inline_list(raw: str) -> object:
    raw = raw.strip()
    if raw.startswith("[") and raw.endswith("]"):
        inner = raw[1:-1].strip()
        if not inner:
            return []
        return [_strip_quotes(item.strip()) for item in inner.split(",")]
    if raw == "true":
        return True
    if raw == "false":
        return False
    return _strip_quotes(raw)


def parse_frontmatter(path: Path) -> tuple[dict[str, object], str]:
    """Parse a leading YAML frontmatter block (`---` ... `---`) and return (data, body)."""
    raw_bytes = path.read_bytes()
    if raw_bytes.startswith(UTF8_BOM):
        raise AssertionError(f"{path} must not contain a UTF-8 BOM")
    text = raw_bytes.decode("utf-8")
    lines = text.splitlines()
    if not lines or lines[0].strip() != "---":
        raise AssertionError(f"{path} must start with '---'")
    try:
        end_idx = lines.index("---", 1)
    except ValueError as exc:
        raise AssertionError(f"{path} is missing closing '---'") from exc

    data: dict[str, object] = {}
    for line in lines[1:end_idx]:
        if not line.strip() or line.lstrip().startswith("#"):
            continue
        match = re.match(r"^([A-Za-z0-9_-]+):\s*(.*)$", line)
        if not match:
            raise AssertionError(f"Unsupported frontmatter line in {path}: {line!r}")
        key, val = match.group(1), match.group(2)
        data[key] = _parse_yaml_scalar_or_inline_list(val)

    body = "\n".join(lines[end_idx + 1 :])
    return data, body


class TestSourceDefinitions(unittest.TestCase):
    """Validate harness-agnostic agent instructions and skills under src/."""

    def test_instructions_are_clean_and_tool_agnostic(self) -> None:
        forbidden_tokens = ("`leader`", "`senior`", "`junior`", "`agent`", "`execute`", "`todo`")
        for role in ROLES:
            inst_path = SRC_DIR / role / "instructions.md"
            self.assertTrue(inst_path.is_file(), f"Missing {inst_path}")
            raw = inst_path.read_bytes()
            self.assertFalse(raw.startswith(UTF8_BOM), f"BOM found in {inst_path}")
            text = raw.decode("utf-8")
            self.assertFalse(text.lstrip().startswith("---"), f"Frontmatter not allowed in {inst_path}")
            self.assertTrue(text.startswith("# Role"), f"{inst_path} must start with '# Role'")
            for token in forbidden_tokens:
                self.assertNotIn(token, text, f"Harness-specific/unprefixed token {token} in {inst_path}")

    def test_skills_metadata_and_uniqueness(self) -> None:
        seen_names: dict[str, Path] = {}
        forbidden_tokens = ("`leader`", "`senior`", "`junior`")

        for role in ROLES:
            skills_root = SRC_DIR / role / "skills"
            self.assertTrue(skills_root.is_dir(), f"Missing {skills_root}")
            skill_dirs = sorted(p for p in skills_root.iterdir() if p.is_dir())
            self.assertGreater(len(skill_dirs), 0, f"No skills found in {skills_root}")

            for skill_dir in skill_dirs:
                skill_md = skill_dir / "SKILL.md"
                self.assertTrue(skill_md.is_file(), f"Missing {skill_md}")
                meta, body = parse_frontmatter(skill_md)

                name = meta.get("name")
                self.assertIsInstance(name, str)
                self.assertEqual(name, skill_dir.name, f"Skill name must match folder in {skill_md}")
                self.assertRegex(name, r"^[a-z0-9]+(-[a-z0-9]+)*$", f"Invalid skill name in {skill_md}")
                self.assertNotIn(name, seen_names, f"Duplicate skill name {name!r} in {skill_md}")
                seen_names[name] = skill_md

                desc = meta.get("description")
                self.assertIsInstance(desc, str)
                self.assertTrue(desc.strip(), f"Empty description in {skill_md}")
                self.assertLessEqual(len(desc), 1024, f"Description > 1024 chars in {skill_md}")

                for token in forbidden_tokens:
                    self.assertNotIn(token, body, f"Unprefixed agent token {token} in {skill_md}")

        self.assertEqual(len(seen_names), 7, f"Expected 7 skills total, found {len(seen_names)}")


class TestHarnessConfigs(unittest.TestCase):
    """Validate Copilot and Antigravity frontmatter, manifests, and script encodings."""

    def _role_skill_names(self, role: str) -> list[str]:
        skills_root = SRC_DIR / role / "skills"
        return sorted(p.name for p in skills_root.iterdir() if p.is_dir() and (p / "SKILL.md").is_file())

    def test_copilot_frontmatter(self) -> None:
        for role in ROLES:
            fm_path = HARNESSES_DIR / "copilot" / "frontmatter" / f"{role}.yaml"
            self.assertTrue(fm_path.is_file(), f"Missing {fm_path}")
            meta, body = parse_frontmatter(fm_path)
            self.assertEqual(body.strip(), "", f"Unexpected body content in {fm_path}")
            self.assertEqual(meta.get("name"), f"myagents-{role}")
            self.assertTrue(str(meta.get("description", "")).strip())

            models = meta.get("model")
            self.assertIsInstance(models, list)
            self.assertGreater(len(models), 0, f"Empty model list in {fm_path}")
            self.assertIn(meta.get("reasoning-effort"), {"low", "medium", "high"})

            skills = meta.get("skills")
            self.assertIsInstance(skills, list)
            self.assertEqual(sorted(skills), self._role_skill_names(role), f"Skill mismatch in {fm_path}")

            tools = meta.get("tools")
            self.assertIsInstance(tools, list)
            if role == "leader":
                self.assertIn("agent", tools)
                self.assertNotIn("edit", tools)

    def test_antigravity_frontmatter(self) -> None:
        for role in ROLES:
            fm_path = HARNESSES_DIR / "antigravity" / "frontmatter" / f"{role}.yaml"
            self.assertTrue(fm_path.is_file(), f"Missing {fm_path}")
            meta, body = parse_frontmatter(fm_path)
            self.assertEqual(body.strip(), "", f"Unexpected body content in {fm_path}")
            self.assertEqual(meta.get("name"), f"myagents-{role}")
            self.assertTrue(str(meta.get("description", "")).strip())
            self.assertIn(meta.get("model"), {"pro", "flash", "flash_lite", "inherit"})

            skills = meta.get("skills")
            self.assertIsInstance(skills, list)
            self.assertEqual(sorted(skills), self._role_skill_names(role), f"Skill mismatch in {fm_path}")

            tools = meta.get("tools")
            self.assertIsInstance(tools, list)
            if role == "leader":
                self.assertIs(meta.get("mainAgent"), True)
                self.assertIs(meta.get("subagent"), False)
                self.assertIn("invoke_subagent", tools)
                self.assertNotIn("edit_file", tools)
                self.assertNotIn("write_file", tools)
            else:
                self.assertIs(meta.get("subagent"), True)

    def test_antigravity_plugin_manifest(self) -> None:
        manifest_path = HARNESSES_DIR / "antigravity" / "plugin.json"
        self.assertTrue(manifest_path.is_file(), f"Missing {manifest_path}")
        raw = manifest_path.read_bytes()
        self.assertFalse(raw.startswith(UTF8_BOM), "plugin.json must not have a UTF-8 BOM")
        manifest = json.loads(raw.decode("utf-8"))
        self.assertEqual(manifest.get("name"), "myagents")
        self.assertTrue(str(manifest.get("description", "")).strip())
        unknown_keys = set(manifest.keys()) - ALLOWED_PLUGIN_KEYS
        self.assertEqual(unknown_keys, set(), f"Unsupported plugin.json keys: {unknown_keys}")

    def test_installer_scripts_encoding(self) -> None:
        for harness in ("copilot", "antigravity"):
            sh_path = HARNESSES_DIR / harness / "install.sh"
            self.assertTrue(sh_path.is_file(), f"Missing {sh_path}")
            sh_bytes = sh_path.read_bytes()
            self.assertNotIn(b"\r", sh_bytes, f"{sh_path} must use LF line endings")
            sh_text = sh_bytes.decode("utf-8")
            self.assertTrue(sh_text.startswith("#!/usr/bin/env bash"), f"{sh_path} missing bash shebang")

            ps1_path = HARNESSES_DIR / harness / "install.ps1"
            self.assertTrue(ps1_path.is_file(), f"Missing {ps1_path}")
            ps1_path.read_bytes().decode("utf-8")


if __name__ == "__main__":
    unittest.main()
