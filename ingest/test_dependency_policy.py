import re
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
REQUIREMENTS_INPUT = ROOT / ".learn_environment" / "ingest-requirements.in"
REQUIREMENTS_LOCK = ROOT / ".learn_environment" / "ingest-requirements.txt"
WORKFLOWS = ROOT / ".github" / "workflows"


class IngestDependencyPolicyTests(unittest.TestCase):
    def test_python_lock_covers_each_direct_requirement_with_hashes(self):
        source = REQUIREMENTS_INPUT.read_text(encoding="utf-8")
        lock = REQUIREMENTS_LOCK.read_text(encoding="utf-8")

        self.assertIn("uv pip compile --generate-hashes --universal --python-version 3.13", lock)
        direct_requirements = [
            line.strip().lower()
            for line in source.splitlines()
            if line.strip() and not line.startswith("#")
        ]
        self.assertTrue(direct_requirements)

        lock_lines = lock.lower().splitlines()
        package_line = re.compile(r"^[a-z0-9_.-]+==")
        for requirement in direct_requirements:
            start = next(
                (index for index, line in enumerate(lock_lines) if line.startswith(requirement)),
                None,
            )
            self.assertIsNotNone(start, requirement)
            end = next(
                (
                    index
                    for index in range(start + 1, len(lock_lines))
                    if package_line.match(lock_lines[index])
                ),
                len(lock_lines),
            )
            self.assertIn("--hash=sha256:", "\n".join(lock_lines[start:end]), requirement)

    def test_active_workflows_pin_actions_and_install_the_hash_lock(self):
        active_workflows = list(WORKFLOWS.glob("*.yml"))
        self.assertTrue(active_workflows)
        contents = "\n".join(path.read_text(encoding="utf-8") for path in active_workflows)

        # Dependabot owns the versions and rewrites the commit and its release comment
        # together; this checks the pin form, not that the comment matches the commit.
        uses = re.findall(r"^\s*(?:-\s*)?uses:\s*(\S.*?)\s*$", contents, re.MULTILINE)
        self.assertTrue(uses)
        pinned = re.compile(r"^[\w.-]+/[\w./-]+@[0-9a-f]{40} # v\d+(?:\.\d+){0,2}$")
        for action in uses:
            self.assertRegex(action, pinned)
        self.assertIsNone(re.search(r"^\s*uses:\s+[^@\s]+@v", contents, re.MULTILINE))
        self.assertEqual(contents.count('python-version: "3.13"'), 2)
        self.assertEqual(
            contents.count(
                "python -m pip install --require-hashes -r .learn_environment/ingest-requirements.txt"
            ),
            2,
        )


if __name__ == "__main__":
    unittest.main()
