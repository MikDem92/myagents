"""End-to-end tests for PowerShell and Bash installers using temporary workspaces."""

from __future__ import annotations

import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

REPO_ROOT = Path(__file__).resolve().parent.parent
HARNESSES_DIR = REPO_ROOT / "harnesses"
ROLES = ("leader", "senior", "junior")
EXPECTED_SKILLS = {
    "orchestration-planning",
    "delegation-brief",
    "work-review",
    "complex-implementation",
    "root-cause-analysis",
    "small-implementation",
    "documentation-writing",
}
UTF8_BOM = b"\xef\xbb\xbf"


def _find_powershell() -> str | None:
    candidates = ("powershell", "pwsh") if os.name == "nt" else ("pwsh",)
    for name in candidates:
        exe = shutil.which(name)
        if exe:
            return exe
    return None


def _find_working_bash() -> str | None:
    exe = shutil.which("bash")
    if not exe:
        return None
    try:
        probe = subprocess.run([exe, "-c", "true"], capture_output=True, text=True, timeout=10)
    except OSError:
        return None
    return exe if probe.returncode == 0 else None


def _run_installer(
    shell_kind: str,
    shell_exe: str,
    script: Path,
    workspace: Path | str,
    *,
    force: bool = False,
    uninstall: bool = False,
) -> subprocess.CompletedProcess[str]:
    if shell_kind == "powershell":
        cmd = [
            shell_exe,
            "-NoProfile",
            "-ExecutionPolicy",
            "Bypass",
            "-File",
            str(script),
            "-Scope",
            "Workspace",
            "-Workspace",
            str(workspace),
        ]
        if force:
            cmd.append("-Force")
        if uninstall:
            cmd.append("-Uninstall")
    else:
        cmd = [
            shell_exe,
            str(script),
            "--scope",
            "workspace",
            "--workspace",
            str(workspace),
        ]
        if force:
            cmd.append("--force")
        if uninstall:
            cmd.append("--uninstall")

    return subprocess.run(cmd, cwd=REPO_ROOT, capture_output=True, text=True, timeout=60)


class TestInstallers(unittest.TestCase):
    """Run install, skip, force, legacy-warning, uninstall, and error-path tests."""

    def _shells_to_test(self) -> list[tuple[str, str]]:
        shells: list[tuple[str, str]] = []

        pwsh_exe = _find_powershell()
        if pwsh_exe:
            shells.append(("powershell", pwsh_exe))
        elif os.environ.get("REQUIRE_PWSH_TESTS") == "1":
            self.fail("REQUIRE_PWSH_TESTS=1 is set, but neither powershell nor pwsh was found")

        bash_exe = _find_working_bash()
        if bash_exe:
            shells.append(("bash", bash_exe))
        elif os.environ.get("REQUIRE_BASH_TESTS") == "1":
            self.fail("REQUIRE_BASH_TESTS=1 is set, but a working bash executable was not found")

        if not shells:
            self.skipTest("No supported shell runtime available")
        return shells

    def _assert_composed_agent(self, path: Path, expected_name: str) -> None:
        self.assertTrue(path.is_file(), f"Missing installed agent file: {path}")
        raw = path.read_bytes()
        self.assertFalse(raw.startswith(UTF8_BOM), f"UTF-8 BOM found in {path}")
        lines = raw.decode("utf-8").splitlines()
        self.assertGreaterEqual(len(lines), 4, f"Agent file too short: {path}")
        self.assertEqual(lines[0], "---", f"First line must be '---' in {path}")
        self.assertIn(f"name: {expected_name}", lines[1 : lines.index("---", 1)])
        closing_idx = lines.index("---", 1)
        self.assertEqual(
            lines[closing_idx + 1],
            "# Role",
            f"Expected '# Role' immediately after closing '---' in {path}",
        )

    def _verify_copilot_lifecycle(self, shell_kind: str, shell_exe: str) -> None:
        script = HARNESSES_DIR / "copilot" / ("install.ps1" if shell_kind == "powershell" else "install.sh")

        with tempfile.TemporaryDirectory() as tmp:
            ws = Path(tmp)
            agents_dir = ws / ".github" / "agents"
            skills_dir = ws / ".github" / "skills"
            agents_dir.mkdir(parents=True)

            # Seed legacy agent file to confirm warning and non-destructive install.
            legacy_file = agents_dir / "leader.agent.md"
            legacy_file.write_text("legacy", encoding="utf-8")

            res = _run_installer(shell_kind, shell_exe, script, ws)
            self.assertEqual(res.returncode, 0, f"Install failed:\n{res.stdout}\n{res.stderr}")
            combined = res.stdout + "\n" + res.stderr
            self.assertIn("Legacy agent file found", combined)
            self.assertTrue(legacy_file.is_file(), "Install must not delete legacy agent files")

            for role in ROLES:
                self._assert_composed_agent(agents_dir / f"myagents-{role}.agent.md", f"myagents-{role}")

            installed_skills = {p.name for p in skills_dir.iterdir() if p.is_dir() and (p / "SKILL.md").is_file()}
            self.assertEqual(installed_skills, EXPECTED_SKILLS)

            # Sentinel edit must survive non-force re-run and be replaced by --force / -Force.
            target_leader = agents_dir / "myagents-leader.agent.md"
            target_leader.write_text("SENTINEL", encoding="utf-8")

            res_skip = _run_installer(shell_kind, shell_exe, script, ws)
            self.assertEqual(res_skip.returncode, 0, f"Skip run failed:\n{res_skip.stdout}\n{res_skip.stderr}")
            self.assertEqual(target_leader.read_text(encoding="utf-8"), "SENTINEL")

            res_force = _run_installer(shell_kind, shell_exe, script, ws, force=True)
            self.assertEqual(res_force.returncode, 0, f"Force run failed:\n{res_force.stdout}\n{res_force.stderr}")
            self._assert_composed_agent(target_leader, "myagents-leader")

            # Uninstall must remove all installed agents, skills, and legacy agent files.
            res_un = _run_installer(shell_kind, shell_exe, script, ws, uninstall=True)
            self.assertEqual(res_un.returncode, 0, f"Uninstall failed:\n{res_un.stdout}\n{res_un.stderr}")
            remaining = [p for p in (ws / ".github").rglob("*") if p.is_file()]
            self.assertEqual(remaining, [], f"Leftover files after uninstall: {remaining}")

            # Non-existent workspace must fail.
            missing_ws = ws / "does-not-exist"
            res_err = _run_installer(shell_kind, shell_exe, script, missing_ws)
            self.assertNotEqual(res_err.returncode, 0)

    def _verify_antigravity_lifecycle(self, shell_kind: str, shell_exe: str) -> None:
        script = HARNESSES_DIR / "antigravity" / ("install.ps1" if shell_kind == "powershell" else "install.sh")

        with tempfile.TemporaryDirectory() as tmp:
            ws = Path(tmp)
            plugin_dir = ws / ".agents" / "plugins" / "myagents"

            res = _run_installer(shell_kind, shell_exe, script, ws)
            self.assertEqual(res.returncode, 0, f"Install failed:\n{res.stdout}\n{res.stderr}")

            manifest_path = plugin_dir / "plugin.json"
            self.assertTrue(manifest_path.is_file(), f"Missing {manifest_path}")
            manifest_bytes = manifest_path.read_bytes()
            self.assertFalse(manifest_bytes.startswith(UTF8_BOM))
            manifest = json.loads(manifest_bytes.decode("utf-8"))
            self.assertEqual(manifest.get("name"), "myagents")

            for role in ROLES:
                self._assert_composed_agent(plugin_dir / "agents" / f"myagents-{role}.md", f"myagents-{role}")

            installed_skills = {
                p.name for p in (plugin_dir / "skills").iterdir() if p.is_dir() and (p / "SKILL.md").is_file()
            }
            self.assertEqual(installed_skills, EXPECTED_SKILLS)

            # Sentinel file must survive non-force re-run and be cleared on -Force / --force.
            sentinel = plugin_dir / "sentinel.txt"
            sentinel.write_text("KEEP", encoding="utf-8")

            res_skip = _run_installer(shell_kind, shell_exe, script, ws)
            self.assertEqual(res_skip.returncode, 0, f"Skip run failed:\n{res_skip.stdout}\n{res_skip.stderr}")
            self.assertTrue(sentinel.is_file())

            res_force = _run_installer(shell_kind, shell_exe, script, ws, force=True)
            self.assertEqual(res_force.returncode, 0, f"Force run failed:\n{res_force.stdout}\n{res_force.stderr}")
            self.assertFalse(sentinel.exists(), "Stale sentinel should be removed by -Force/--force")
            self._assert_composed_agent(plugin_dir / "agents" / "myagents-leader.md", "myagents-leader")

            res_un = _run_installer(shell_kind, shell_exe, script, ws, uninstall=True)
            self.assertEqual(res_un.returncode, 0, f"Uninstall failed:\n{res_un.stdout}\n{res_un.stderr}")
            self.assertFalse(plugin_dir.exists(), f"Plugin directory still exists: {plugin_dir}")

            # Non-existent workspace must fail.
            missing_ws = ws / "does-not-exist"
            res_err = _run_installer(shell_kind, shell_exe, script, missing_ws)
            self.assertNotEqual(res_err.returncode, 0)

    def test_copilot_installers(self) -> None:
        for shell_kind, shell_exe in self._shells_to_test():
            with self.subTest(shell=shell_kind):
                self._verify_copilot_lifecycle(shell_kind, shell_exe)

    def test_antigravity_installers(self) -> None:
        for shell_kind, shell_exe in self._shells_to_test():
            with self.subTest(shell=shell_kind):
                self._verify_antigravity_lifecycle(shell_kind, shell_exe)


if __name__ == "__main__":
    unittest.main()
