import copy
import json
import os
from pathlib import Path
import re
import subprocess
import tempfile
import tomllib
import unittest


def yaml(path):
    return json.loads(subprocess.check_output(["yq", "-o=json", ".", path]))


jobs = yaml(".github/workflows/ci.yml")["jobs"]
gate = jobs["ci-passed"]
areas = set(jobs["changes"]["outputs"])
migration = "prisma/migrations/old/migration.sql"


def run(script, cwd, **env):
    return subprocess.run(["bash", "-eo", "pipefail", "-c", script], cwd=cwd,
                          env={**os.environ, **env}, capture_output=True, text=True)


class Workflow(unittest.TestCase):
    def select(self, *paths, event="pull_request", before=(), reject=False):
        with tempfile.TemporaryDirectory() as tmp:
            def git(*args):
                subprocess.run(["git", "-c", "user.email=test@example.org", "-c", "user.name=Test", *args],
                               cwd=tmp, check=True, capture_output=True)

            def commit(files):
                for name in files:
                    path = Path(tmp, name)
                    path.parent.mkdir(parents=True, exist_ok=True)
                    path.write_text("-- comment\n" if path.exists() else "SELECT 1;\n")
                git("add", ".")
                git("commit", "--allow-empty", "-qm", "fixture")

            git("init", "-q")
            commit(before)
            for name in set(before) - set(paths):
                Path(tmp, name).unlink()
            commit(paths)
            output = Path(tmp, "output")
            result = run(jobs["changes"]["steps"][-1]["run"], tmp, EVENT=event,
                         RUNNER_TEMP=tmp, GITHUB_OUTPUT=str(output))
            if reject:
                self.assertEqual(result.returncode, 1, result)
                self.assertIn(migration, result.stdout)
                return
            self.assertEqual(result.returncode, 0, result)
            flags = dict(line.split("=") for line in output.read_text().splitlines())
            self.assertEqual(set(flags), areas)
            self.assertLessEqual(set(flags.values()), {"true", "false"})
            return {name for name, flag in flags.items() if flag == "true"}

    def test_paths(self):
        for path, expected in {
            "frontend/README.md": "",
            "prisma/seed/README.md": "",
            "prisma/seed/players/SOURCES.md": "",
            "prisma/seed/free-agents/SOURCES.md": "backend database",
            "frontend/src/App.tsx": "frontend",
            "frontend/e2e/test.ts": "frontend",
            "backend/api/test/integration.mjs": "backend release",
            "backend/api/http.ml": "backend ops release",
            "backend/nba_sim.opam.locked": "backend ops release",
            "infra/terraform/network.tf": "terraform ops release",
            "infra/tests/release.sh": "release ops",
            "infra/scripts/dump.py": "backend ops release",
            "infra/scripts/dev.sh": "bootstrap ops release",
            "Dockerfile": "release",
            "mise.toml": " ".join(areas),
            "prisma/package.json": "backend database",
            "prisma/package-lock.json": "backend database",
            "prisma/prisma.config.ts": "backend database",
            "prisma/migrations/new/migration.sql": "backend database ops",
            "docs/api.md": "backend",
        }.items():
            with self.subTest(path=path):
                self.assertEqual(self.select(path), set(expected.split()))
        self.assertEqual(self.select(event="push"), areas)
        self.assertEqual(self.select(".github/workflows/ci.yml"), areas - {"release"})
        self.assertEqual(self.select("prisma/test/x", before=("frontend/src/old name.ts",)),
                         {"frontend", "database"})

    def test_applied_history(self):
        for paths in [(), (migration,), ("prisma/migrations/renamed/migration.sql",)]:
            self.select(*paths, before=(migration,), reject=True)

    def test_gate(self):
        def passes(results, event="pull_request"):
            return run(gate["steps"][-1]["run"], ".", RESULTS=json.dumps(results),
                       GITHUB_EVENT_NAME=event).returncode == 0

        results = {key: {"result": "success"} for key in gate["needs"]}
        results["changes"]["outputs"] = dict.fromkeys(areas, "true")
        self.assertTrue(passes(results, "push"))
        for key in results:
            for value in ["skipped", "failure", "cancelled"]:
                invalid = copy.deepcopy(results)
                invalid[key]["result"] = value
                self.assertFalse(passes(invalid), (key, value))
        results["changes"]["outputs"]["release"] = "false"
        results["release"]["result"] = "skipped"
        self.assertTrue(passes(results))
        self.assertFalse(passes(results, "push"))
        for key in areas:
            results["changes"]["outputs"][key] = "false"
            results[key]["result"] = "skipped"
        results["e2e"]["result"] = "skipped"
        results["e2e-report"]["result"] = "skipped"
        self.assertTrue(passes(results))
        self.assertFalse(passes(results, "push"))
        del results["changes"]["outputs"]["frontend"]
        self.assertFalse(passes(results))

    def test_policy(self):
        rules = json.loads(Path(".github/rulesets/ci-passed.json").read_text())["rules"]
        checks = next(r for r in rules if r["type"] == "required_status_checks")["parameters"]
        contexts = [check["context"] for check in checks["required_status_checks"]]
        self.assertEqual(set(gate["needs"]), set(jobs) - {"ci-passed"})
        names = [job["name"] for job in jobs.values()]
        names.append(yaml(".github/workflows/secrets.yml")["jobs"]["trufflehog"]["name"])
        analyze = yaml(".github/workflows/codeql.yml")["jobs"]["analyze"]
        for language in analyze["strategy"]["matrix"]["language"]:
            names.append(analyze["name"].replace("${{ matrix.language }}", language))
        self.assertCountEqual(contexts, [gate["name"], *names[len(jobs):]])
        for context in contexts:
            self.assertEqual(names.count(context), 1)
        for check in checks["required_status_checks"]:
            self.assertEqual(check["integration_id"], 15368)

    def test_node_pin(self):
        pins = tomllib.loads(Path("mise.toml").read_text())["tools"]
        image = Path("infra/Dockerfile").read_text()
        self.assertEqual(re.findall(r"^FROM .*node:([0-9.]+)-", image, re.M), [pins["node"]])

    def test_warm_npm_setup(self):
        steps = yaml(".github/actions/mise-env/action.yml")["runs"]["steps"]
        setup = next(step for step in steps if step["name"] == "Install project dependencies")
        with tempfile.TemporaryDirectory() as tmp:
            for frontend_hit, prisma_hit, missing in [
                ("true", "true", []),
                ("true", "false", ["prisma"]),
                ("false", "true", ["frontend"]),
                ("false", "false", ["frontend", "prisma"]),
            ]:
                result = run('mise() { echo "$@"; }\n' + setup["run"], tmp, AREAS="backend frontend prisma",
                             FRONTEND_CACHE_HIT=frontend_hit, PRISMA_CACHE_HIT=prisma_hit)
                self.assertEqual(result.returncode, 0, result)
                self.assertEqual(result.stdout.splitlines(),
                                 [f"run --skip-tools setup {area}" for area in ["backend", *missing]])


if __name__ == "__main__":
    unittest.main()
