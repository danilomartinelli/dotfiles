"""Post-install reconciliation through its executable, with isolated packages."""

import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[2]

# Stands in for the Node that runs Claude Code's package installer, recording
# the call and printing what that installer prints.
NODE_COMMAND = '''import json
import os
import sys

with open(os.environ["EVENTS"], "a") as stream:
    stream.write(json.dumps(["node", *sys.argv[1:]]) + "\\n")
print("package installer output")
print("package installer diagnostic", file=sys.stderr)
sys.exit(int(os.environ.get("FAIL_NODE", "0")))
'''


class PostInstallTest(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory(prefix="dotfiles-post-install-")
        self.addCleanup(self.temporary.cleanup)
        self.root = Path(self.temporary.name).resolve()
        self.checkout = self.root / "fixture checkout"
        for name in ("_scripts", "mise"):
            (self.checkout / name).mkdir(parents=True)
        for name in ("mise-policy", "trusted-roots", "installer-output.sh",
                     "declared_software.py"):
            shutil.copy2(ROOT / "_scripts" / name, self.checkout / "_scripts")
        for name in ("_post-install.sh", "_extras.py"):
            shutil.copy2(ROOT / "mise" / name, self.checkout / "mise")
        (self.checkout / "mise/config.toml").write_text(
            '[tools]\npython = "1.0.0"\n'
            '"pipx:mdformat" = { version = "1.0.0", '
            'uvx_args = "--with mdformat-gfm==1.0.0" }\n'
        )
        self.lock = self.checkout / "mise/mise.lock"
        self.lock.write_text('[[tools.python]]\nversion = "1.0.0"\n'
                             '[[tools."pipx:mdformat"]]\nversion = "1.0.0"\n')
        self.original_lock = self.lock.read_bytes()
        self.bin = self.root / "bin"
        self.bin.mkdir()
        (self.root / "home").mkdir()
        self.write_executable(self.bin / "mise", (ROOT / "tests/_support/mise.py").read_text())
        self.events = self.root / "events.jsonl"
        self.trace = self.root / "trace.jsonl"
        self.environment = {
            "HOME": str(self.root / "home"),
            "PATH": f"{self.bin}:/usr/bin:/bin",
            "EVENTS": str(self.events),
            "FAKE_MISE_TRACE": str(self.trace),
            "DOTFILES_ROOT": "/unrelated-checkout",
        }
        self.write_executable(self.bin / "node", NODE_COMMAND)

    def write_executable(self, path, program):
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(f"#!{sys.executable}\n" + program)
        path.chmod(0o755)

    def invoke(self, **overrides):
        self.events.write_text("")
        self.trace.write_text("")
        return subprocess.run(
            ["/bin/sh", str(self.checkout / "mise/_post-install.sh")],
            cwd=self.root, env={**self.environment, **overrides},
            capture_output=True, text=True,
        )

    def commands(self):
        return [json.loads(line) for line in self.events.read_text().splitlines()]

    def claude_package(self):
        directory = self.root / "claude package"
        script = directory / "lib/node_modules/@anthropic-ai/claude-code/install.cjs"
        script.parent.mkdir(parents=True)
        script.write_text("fixture package installer\n")
        self.environment["FAKE_MISE_CLAUDE_HOME"] = str(directory)
        return script

    def formatter_package(self, versions):
        directory = self.root / "formatter package"
        environment = directory / "venv/bin"
        environment.mkdir(parents=True)
        (environment / "mdformat").write_text("fixture formatter\n")
        (directory / "bin").mkdir()
        (directory / "bin/mdformat").symlink_to(environment / "mdformat")
        self.versions = directory / "versions.json"
        self.versions.write_text(json.dumps(versions))
        self.write_executable(environment / "python", '''import os
from pathlib import Path
import sys
status = int(os.environ.get("FAIL_PYTHON_INSPECTION", "0"))
if status:
    sys.exit(status)
print((Path(__file__).resolve().parents[2] / "versions.json").read_text())
''')
        (self.bin / "python3").symlink_to(sys.executable)
        self.environment.update({
            "FAKE_MISE_MDFORMAT_HOME": str(directory),
            "FAKE_MISE_EXTRAS_FILE": str(self.versions),
            "FAKE_MISE_EXTRAS": '{"mdformat-gfm": "1.0.0"}',
        })

    def test_absent_packages_skip_repairs_without_installing_or_linking(self):
        result = self.invoke()
        self.assertEqual(0, result.returncode, result.stderr)
        self.assertEqual([
            ["mise", "prune", "--yes"],
            ["mise", "where", "pipx:mdformat"],
            ["mise", "where", "npm:@anthropic-ai/claude-code"],
        ], self.commands())
        self.assertEqual("", result.stdout + result.stderr)
        self.assertFalse((self.root / "home/.config").exists())
        self.assertEqual(self.original_lock, self.lock.read_bytes())
        for line in self.trace.read_text().splitlines():
            call = json.loads(line)
            self.assertTrue(call["locked"])
            self.assertEqual(str(self.checkout / "mise/config.toml"), call["config"])
            self.assertEqual(str(self.checkout), call["cwd"])

    def test_prune_precedes_formatter_refresh_and_the_claude_postinstall(self):
        self.formatter_package({"mdformat-gfm": "0.4.1"})
        script = self.claude_package()
        result = self.invoke()
        self.assertEqual(0, result.returncode, result.stderr)
        self.assertEqual({"mdformat-gfm": "1.0.0"}, json.loads(self.versions.read_text()))
        commands = self.commands()
        self.assertLess(commands.index(["mise", "prune", "--yes"]),
                        commands.index(["mise", "install", "--force", "pipx:mdformat"]))
        self.assertLess(commands.index(["mise", "install", "--force", "pipx:mdformat"]),
                        commands.index(["node", str(script)]))
        self.assertEqual(self.original_lock, self.lock.read_bytes())
        self.assertEqual("", result.stderr)

    def test_matching_formatter_pins_need_no_refresh(self):
        self.formatter_package({"mdformat-gfm": "1.0.0"})
        result = self.invoke()
        self.assertEqual(0, result.returncode, result.stderr)
        self.assertIn("extras match their declared pins", result.stdout)
        self.assertFalse(any(call[:2] == ["mise", "install"] for call in self.commands()))

    def test_missing_formatter_interpreter_requests_a_refresh(self):
        self.formatter_package({"mdformat-gfm": "1.0.0"})
        interpreter = self.root / "formatter package/venv/bin/python"
        interpreter.unlink()
        interpreter.symlink_to(self.root / "pruned runtime/bin/python")
        result = self.invoke()
        self.assertIn(["mise", "install", "--force", "pipx:mdformat"], self.commands())
        self.assertIn("rebuild its missing Python environment", result.stdout)
        # The fake installer rebuilds nothing, so the refresh is not believed.
        self.assertEqual(1, result.returncode)
        self.assertIn("still differ", result.stderr)

    def test_formatter_failures_stop_before_the_claude_postinstall(self):
        self.formatter_package({"mdformat-gfm": "0.4.1"})
        self.claude_package()
        cases = (
            ({"FAIL_PYTHON_INSPECTION": "7"}, "could not inspect"),
            ({"FAIL_MISE_INSTALL": "1"}, "Mise formatter reconciliation failed"),
            ({"FAKE_MISE_EXTRAS": '{"mdformat-gfm": "0.4.1"}'}, "still differ"),
        )
        for overrides, diagnostic in cases:
            with self.subTest(overrides=overrides):
                result = self.invoke(**overrides)
                self.assertEqual(1, result.returncode)
                self.assertIn(diagnostic, result.stderr)
                self.assertIn("Failed to reconcile Mise formatter plugins", result.stderr)
                self.assertFalse(any(call[0] == "node" for call in self.commands()))

    def test_prune_failure_still_allows_the_claude_postinstall(self):
        script = self.claude_package()
        result = self.invoke(FAIL_MISE_PRUNE="7")
        self.assertEqual(0, result.returncode, result.stderr)
        self.assertEqual("", result.stderr)
        self.assertIn(["node", str(script)], self.commands())

    def test_lookup_errors_skip_present_packages(self):
        self.claude_package()
        result = self.invoke(FAIL_MISE_WHERE="7")
        self.assertEqual(0, result.returncode, result.stderr)
        self.assertEqual("", result.stdout + result.stderr)
        self.assertFalse(any(call[0] == "node" for call in self.commands()))

    def test_claude_package_installer_runs_again_and_hides_its_output(self):
        script = self.claude_package()
        for _ in range(2):
            result = self.invoke()
            self.assertEqual(0, result.returncode, result.stderr)
            self.assertIn(["node", str(script)], self.commands())
            self.assertIn("claude native binary installed", result.stdout)
            self.assertNotIn("package installer output", result.stdout)
            self.assertEqual("", result.stderr)

    def test_missing_claude_installer_skips_its_step(self):
        self.claude_package().unlink()
        result = self.invoke()
        self.assertEqual(0, result.returncode, result.stderr)
        self.assertFalse(any(call[0] == "node" for call in self.commands()))
        self.assertEqual("", result.stdout + result.stderr)

    def test_claude_failure_warns_without_failing_the_run(self):
        script = self.claude_package()
        result = self.invoke(FAIL_NODE="7")
        self.assertEqual(0, result.returncode)
        self.assertIn(f"claude postinstall failed — run manually: node {script}", result.stderr)
        self.assertNotIn("package installer diagnostic", result.stderr)
        self.assertNotIn("claude native binary installed", result.stdout)


if __name__ == "__main__":
    unittest.main()
