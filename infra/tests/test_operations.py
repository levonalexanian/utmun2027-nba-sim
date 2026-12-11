import contextlib
from pathlib import Path
import importlib.util
import io
import json
import os
import shutil
import sqlite3
import subprocess
import tempfile
from types import SimpleNamespace
import unittest
from unittest.mock import patch


INFRA = Path(__file__).resolve().parents[1]
module_spec = importlib.util.spec_from_file_location("manage", INFRA / "scripts/manage.py")
manage = importlib.util.module_from_spec(module_spec)
module_spec.loader.exec_module(manage)


def make_db(path):
    with sqlite3.connect(path) as db:
        db.executescript("CREATE TABLE Team (id INTEGER PRIMARY KEY); INSERT INTO Team VALUES (1);")


class OperationsTest(unittest.TestCase):
    def test_checkpoint_roundtrip_and_missing_references(self):
        with tempfile.TemporaryDirectory() as staging:
            root = Path(staging)
            main_db = root / "main.db"
            make_db(main_db)
            snapshots = root / "snapshots"
            snapshots.mkdir()
            valid, absent = "a" * 32 + ".db", "b" * 32 + ".db"
            make_db(snapshots / valid)
            with sqlite3.connect(main_db) as db:
                db.executescript("CREATE TABLE LeagueTransaction (id INTEGER PRIMARY KEY, snapshotFile TEXT);")
                db.executemany("INSERT INTO LeagueTransaction(snapshotFile) VALUES (?)", [(valid,), (absent,)])
            archive = root / "undo.tar.gz"
            checkpoint = INFRA / "host/checkpoint.py"
            subprocess.run(["python3", checkpoint, "pack", main_db, archive, snapshots], check=True)
            for name, archive_path, expected in (("restore", archive, valid), ("replica", root / "missing", None)):
                recovered = root / (name + ".db")
                shutil.copyfile(main_db, recovered)
                undo = root / name
                undo.mkdir()
                subprocess.run(["python3", checkpoint, "install", recovered, undo, archive_path], check=True)
                with sqlite3.connect(recovered) as db:
                    self.assertEqual(db.execute("SELECT snapshotFile FROM LeagueTransaction ORDER BY id").fetchall(),
                                     [(expected,), (None,)])
                self.assertEqual([item.name for item in undo.iterdir()], [expected] if expected else [])
            with sqlite3.connect(main_db) as db:
                db.execute("INSERT INTO Team VALUES (2)")
            with contextlib.redirect_stderr(io.StringIO()):
                result = subprocess.run(["python3", checkpoint, "install", main_db, undo, archive],
                                        capture_output=True, text=True)
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("digest does not match", result.stderr)

    def test_ssm_poll_retries_transient_errors_and_prints_terminal_details(self):
        events = [
            "fixture-id", manage.AwsError("InvocationDoesNotExist"), manage.AwsError("AWS CLI request timed out."),
            json.dumps({"Status": "InProgress"}),
            json.dumps({"Status": "Failed", "StatusDetails": "Delivery Timed Out"}),
        ]
        with patch.object(manage, "aws", side_effect=events) as aws, patch.object(manage.time, "sleep"):
            with contextlib.redirect_stdout(io.StringIO()):
                with self.assertRaisesRegex(SystemExit, "fixture-id.*Delivery Timed Out"):
                    manage.run_on_host({"instance_id": "fixture", "aws_region": "us-west-2"}, "true")
        self.assertEqual(aws.call_count, 5)
        self.assertTrue(all(call.kwargs["timeout"] <= 20 for call in aws.call_args_list[1:]))

    def test_cloudflare_failure_does_not_write_either_parameter(self):
        with tempfile.TemporaryDirectory() as staging:
            token = Path(staging, "token")
            token.write_text("a" * 32)
            outputs = {"cloudflare_account_id": "fixture-account", "tunnel_id": "fixture-tunnel",
                       "secret_prefix": "/applied/test", "aws_region": "us-west-2"}
            with patch.dict(os.environ, {"ADMIN_TOKEN_FILE": str(token), "CLOUDFLARE_API_TOKEN": "fixture"}):
                with patch.object(manage, "aws") as aws, patch.object(manage.urllib.request, "urlopen",
                        return_value=contextlib.nullcontext(io.StringIO('{"success":false,"result":"unused","errors":[{"code":1000}]}'))):
                    with self.assertRaisesRegex(SystemExit, "1000"):
                        manage.set_secrets(outputs)
                    aws.assert_not_called()
                response = io.StringIO('{"success":true,"result":"connector-fixture"}')
                with patch.object(manage, "aws") as aws, patch.object(manage.urllib.request, "urlopen",
                        return_value=contextlib.nullcontext(response)) as urlopen:
                    with contextlib.redirect_stdout(io.StringIO()):
                        manage.set_secrets(outputs)
                    self.assertIn("/fixture-account/cfd_tunnel/fixture-tunnel/token", urlopen.call_args.args[0].full_url)
                    paths = [json.loads(call.kwargs["payload"])["Name"] for call in aws.call_args_list]
                    self.assertEqual(paths, ["/applied/test/admin-token", "/applied/test/tunnel-token"])

    def test_invalid_cli_shape_has_no_cloud_dependency(self):
        with patch.object(manage, "verify_account") as verify, patch.object(manage, "terraform_outputs") as outputs:
            with patch.object(manage.os.sys, "argv", ["manage", "unknown"]), contextlib.redirect_stderr(io.StringIO()):
                with self.assertRaises(SystemExit) as error:
                    manage.main()
            self.assertEqual(error.exception.code, 2)
            verify.assert_not_called()
            outputs.assert_not_called()

    def test_dump_requires_loopback_or_https_and_does_not_follow_redirect(self):
        module_spec = importlib.util.spec_from_file_location("dump", INFRA / "scripts/dump.py")
        dump = importlib.util.module_from_spec(module_spec)
        module_spec.loader.exec_module(dump)
        with tempfile.TemporaryDirectory() as staging, patch.object(dump.subprocess, "run",
                return_value=SimpleNamespace(stdout="302", returncode=0)) as run:
            with self.assertRaisesRegex(SystemExit, "HTTPS"):
                dump.download(Path(staging), "http://remote.invalid", "fake-secret")
            run.assert_not_called()
            with self.assertRaisesRegex(SystemExit, "HTTP 302"):
                dump.download(Path(staging), "http://127.0.0.1:8080", "fake-secret")
            self.assertNotIn("fake-secret", " ".join(map(str, run.call_args.args[0])))
            self.assertIn("fake-secret", run.call_args.kwargs["input"])
            self.assertEqual(list(Path(staging).iterdir()), [])


if __name__ == "__main__":
    unittest.main()
