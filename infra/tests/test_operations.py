import contextlib
from pathlib import Path
import importlib.util
import io
import http.server
import threading
import tarfile
import json
import os
import shlex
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
    with contextlib.closing(sqlite3.connect(path)) as db, db:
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
            with contextlib.closing(sqlite3.connect(snapshots / valid)) as db, db:
                db.execute("INSERT INTO Team VALUES (42)")
            (snapshots / absent).write_bytes(b"bad database")
            with contextlib.closing(sqlite3.connect(main_db)) as db, db:
                db.executescript("CREATE TABLE LeagueTransaction (id INTEGER PRIMARY KEY, snapshotFile TEXT);")
                db.executemany("INSERT INTO LeagueTransaction(snapshotFile) VALUES (?)", [(valid,), (absent,)])
            archive = root / "undo.tar.gz"
            checkpoint = INFRA / "host/checkpoint.py"
            subprocess.run(["python3", checkpoint, "pack", main_db, archive, snapshots], check=True)
            with contextlib.closing(sqlite3.connect(main_db)) as db, db:
                self.assertEqual(db.execute("SELECT snapshotFile FROM LeagueTransaction ORDER BY id").fetchall(),
                                 [(valid,), (None,)])
            with tarfile.open(root / "partial", "w:gz") as bundle:
                digest = tarfile.TarInfo("database.sha256")
                digest.size = 64
                bundle.addfile(digest, io.BytesIO(manage.digest(main_db).encode()))
            with self.assertRaisesRegex(ValueError, "Incomplete"):
                manage.checkpoint.unpack(main_db, root / "partial", root)
            for name, archive_path, expected in (("restore", archive, valid), ("replica", root / "missing", None)):
                recovered = root / (name + ".db")
                shutil.copyfile(main_db, recovered)
                undo = root / name
                undo.mkdir()
                subprocess.run(["python3", checkpoint, "install", recovered, undo, archive_path], check=True)
                with contextlib.closing(sqlite3.connect(recovered)) as db, db:
                    self.assertEqual(db.execute("SELECT snapshotFile FROM LeagueTransaction ORDER BY id").fetchall(),
                                     [(expected,), (None,)])
                self.assertEqual([item.name for item in undo.iterdir()], [expected] if expected else [])
                if expected:
                    self.assertEqual((undo / valid).read_bytes(), (snapshots / valid).read_bytes())
            with contextlib.closing(sqlite3.connect(main_db)) as db, db:
                db.execute("INSERT INTO Team VALUES (2)")
            result = subprocess.run(["python3", checkpoint, "install", main_db, undo, archive],
                                        capture_output=True, text=True)
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("digest does not match", result.stderr)

    def test_missing_legacy_undo_waits_for_audit_migration(self):
        with tempfile.TemporaryDirectory() as staging:
            path = Path(staging, "legacy.db")
            migrations = sorted((INFRA.parent / "prisma/migrations").glob("*/migration.sql"))
            with contextlib.closing(sqlite3.connect(path)) as db, db:
                for sql in migrations:
                    if sql.parent.name == "20261211153000_league_office_audit":
                        break
                    db.executescript(sql.read_text())
                db.executescript((INFRA.parent / "prisma/seed/00_league.sql").read_text())
                db.execute("""INSERT INTO LeagueTransaction(seasonId,kind,notes,simDay,snapshotFile)
                              VALUES(1,'SIM_RUN','legacy',0,?)""", ("a" * 32 + ".db",))
            manage.checkpoint.pack(path, Path(staging, "archive"), [])
            manage.checkpoint.prune_references(path, set())
            with contextlib.closing(sqlite3.connect(path)) as db, db:
                self.assertEqual(len(manage.checkpoint.references(db)), 1)
                for sql in migrations:
                    if sql.parent.name >= "20261211153000_league_office_audit":
                        db.executescript(sql.read_text())
            manage.checkpoint.prune_references(path, set(), live=True)
            with contextlib.closing(sqlite3.connect(path)) as db:
                self.assertFalse(manage.checkpoint.references(db))
                self.assertEqual(db.execute("PRAGMA foreign_key_check").fetchall(), [])

    def test_database_checks_and_fingerprints(self):
        with tempfile.TemporaryDirectory() as staging:
            path = Path(staging, "league.db")
            path.touch()
            with self.assertRaises(ValueError):
                manage.valid_database(path)
            make_db(path)
            hashes = []
            with contextlib.closing(sqlite3.connect(path)) as db, db:
                db.executescript("CREATE TABLE Notes (id INTEGER REFERENCES Team, note TEXT);")
                for text in ("a\0b", "a\0c"):
                    db.execute("DELETE FROM Notes")
                    db.execute("INSERT INTO Notes VALUES (1, ?)", (text,))
                    db.commit()
                    with contextlib.redirect_stdout(io.StringIO()) as result:
                        manage.checkpoint.fingerprint(path)
                    hashes.append(result.getvalue())
                self.assertNotEqual(*hashes)
                db.execute("INSERT INTO Notes VALUES (2, 'invalid')")
            with self.assertRaisesRegex(ValueError, "foreign_key_check"):
                manage.valid_database(path)

    def test_restore_refuses_stale_files_and_skips_failed_rollouts(self):
        with tempfile.TemporaryDirectory() as staging:
            target = Path(staging, "out.db")
            def aws(service, action, *args, **kwargs):
                if action == "list-objects-v2":
                    return json.dumps([[i, "snapshots/x-" + label + ".db"] for i, label in
                                       enumerate(["manual", "failed", "rollout", "isolated"])])
                if action == "get-object":
                    raise manage.AwsError("NoSuchKey")
                self.assertEqual(args[-2], "s3://bucket/snapshots/x-manual.db")
                make_db(args[-1])
            with patch.object(manage, "aws", side_effect=aws):
                for suffix in ("-wal", "-shm", "-journal", ".undo.tar.gz"):
                    old = Path(str(target) + suffix)
                    old.symlink_to("absent")
                    with self.assertRaises(FileExistsError):
                        manage.restore(target, "latest", {"backup_bucket": "bucket", "aws_region": "test"})
                    self.assertFalse(target.exists())
                    old.unlink()

    def test_alert_commissioning_waits_for_metrics_and_alarm_recovery(self):
        outputs = {"aws_region": "us-west-2", "recovery_alarms": {
            key: {"namespace": "nba", "metric": key} for key in ("backup", "replica")
        }}
        metric = '{"Datapoints":[{"Sum":1}]}'
        alarms = [{"AlarmName": name, "StateValue": "OK"} for name in outputs["recovery_alarms"]]
        responses = [metric, '{"Datapoints":[]}', metric, '{"MetricAlarms":[]}', json.dumps({"MetricAlarms": alarms})]
        with patch.object(manage, "aws", side_effect=responses), patch.object(manage, "run_on_host") as host, \
                patch.object(manage.time, "sleep") as sleep:
            manage.check_alerts(outputs)
            self.assertEqual(sleep.call_count, 2)
            self.assertIn("nba-backup.service", host.call_args.args[1])
            self.assertIn("nba-replica-probe.service", host.call_args.args[1])

    def test_operator_deploy_request_is_stable_and_rejects_pending_writes(self):
        with tempfile.TemporaryDirectory() as staging:
            root = Path(staging)
            source = root / "source.db"
            make_db(source)
            bundle = root / "release.tgz"
            bundle.write_bytes(b"fixture")
            outputs = {"backup_bucket": "test", "aws_region": "us-west-2", "host_env": "AWS_REGION=us-west-2"}
            args = SimpleNamespace(mode="snapshot", source=source, bundle=bundle, expected="none", deploy_id="id")
            with patch.object(manage, "validate_bundle"), patch.object(manage, "aws") as aws, \
                    patch.object(manage, "run_on_host") as host:
                wal = Path(str(source) + "-wal")
                wal.write_bytes(b"pending")
                with self.assertRaisesRegex(SystemExit, "pending"):
                    manage.deploy(outputs, args)
                aws.assert_not_called()
                wal.unlink()
                manage.deploy(outputs, args)
                manage.deploy(outputs, args)
                self.assertEqual(host.call_args_list[0], host.call_args_list[1])
                command = shlex.split(host.call_args.args[1].splitlines()[-1])
                key = "releases/restore-" + manage.digest(source) + ".db"
                digest = manage.request_digest(manage.digest(bundle), "snapshot", key, "", "none")
                self.assertEqual(command[-6:], ["snapshot", key, "", "id", digest, "none"])
                self.assertIn(f"s3://test/{key}", aws.call_args_list[0].args)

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
                with patch.object(manage, "aws") as aws, patch.object(manage.urllib.request.OpenerDirector, "open",
                        return_value=contextlib.nullcontext(io.StringIO('{"success":false,"result":"unused","errors":[{"code":1000}]}'))):
                    with self.assertRaisesRegex(SystemExit, "1000"):
                        manage.set_secrets(outputs)
                    aws.assert_not_called()
                response = io.StringIO('{"success":true,"result":"connector-fixture"}')
                with patch.object(manage, "aws") as aws, patch.object(manage.urllib.request.OpenerDirector, "open",
                        return_value=contextlib.nullcontext(response)) as urlopen:
                    with contextlib.redirect_stdout(io.StringIO()):
                        manage.set_secrets(outputs)
                    self.assertIn("/fixture-account/cfd_tunnel/fixture-tunnel/token", urlopen.call_args.args[0].full_url)
                    for call, (key, value) in zip(aws.call_args_list, [
                        ("admin-token", "a" * 32), ("tunnel-token", "connector-fixture"),
                    ], strict=True):
                        self.assertEqual(call.args, ("ssm", "put-parameter", "--cli-input-json", "file:///dev/stdin"))
                        self.assertEqual(call.kwargs["region"], "us-west-2")
                        self.assertEqual(json.loads(call.kwargs["payload"]), {
                            "Name": "/applied/test/" + key, "Value": value, "Type": "SecureString", "Overwrite": True,
                        })
                requests = []
                class Handler(http.server.BaseHTTPRequestHandler):
                    def do_POST(self):
                        requests.append(json.loads(self.rfile.read(int(self.headers["Content-Length"]))))
                        self.send_response(200)
                        self.end_headers()
                        self.wfile.write(b'{"Version":1}')
                    def do_GET(self):
                        requests.append(self.path)
                        self.send_response(302)
                        self.send_header("Location", "/other")
                        self.end_headers()

                with http.server.HTTPServer(("127.0.0.1", 0), Handler) as server:
                    threading.Thread(target=server.serve_forever, daemon=True).start()
                    try:
                        endpoint = f"http://127.0.0.1:{server.server_port}"
                        with patch.dict(os.environ, AWS_ENDPOINT_URL_SSM=endpoint, AWS_ACCESS_KEY_ID="fixture",
                                        AWS_SECRET_ACCESS_KEY="fixture", AWS_CONFIG_FILE="/dev/null",
                                        AWS_SHARED_CREDENTIALS_FILE="/dev/null", NO_PROXY="127.0.0.1"):
                            os.environ.pop("AWS_PROFILE", None)
                            os.environ.pop("AWS_DEFAULT_PROFILE", None)
                            for call in aws.call_args_list:
                                manage.aws(*call.args, **call.kwargs)
                        self.assertEqual(requests, [json.loads(call.kwargs["payload"]) for call in aws.call_args_list])
                        with self.assertRaises(manage.urllib.error.HTTPError):
                            manage.urllib.request.build_opener(manage.RejectRedirect).open(endpoint + "/token")
                        self.assertEqual(requests[2:], ["/token"])
                    finally:
                        server.shutdown()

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
            self.assertEqual(run.call_args.args[0][1], "-q")
            self.assertNotIn("fake-secret", " ".join(map(str, run.call_args.args[0])))
            self.assertIn("fake-secret", run.call_args.kwargs["input"])
            self.assertEqual(list(Path(staging).iterdir()), [])
        calls = []
        with tempfile.TemporaryDirectory() as staging:
            root = Path(staging)
            make_db(root / "db")
            class Handler(http.server.BaseHTTPRequestHandler):
                def do_GET(self):
                    calls.append(self.path)
                    if len(calls) == 1:
                        self.send_response(302)
                        self.send_header("Location", "/redirected")
                        self.end_headers()
                        return
                    self.send_response(200)
                    self.send_header("Content-Disposition", "attachment; filename=out.db")
                    self.end_headers()
                    self.wfile.write((root / "db").read_bytes())
            with http.server.HTTPServer(("127.0.0.1", 0), Handler) as server:
                threading.Thread(target=server.serve_forever, daemon=True).start()
                try:
                    url = f"http://127.0.0.1:{server.server_port}"
                    with self.assertRaisesRegex(SystemExit, "302"):
                        dump.download(root, url, "  fake+/=  ")
                    self.assertEqual(calls, ["/api/admin/dump"])
                    (root / "out.db-wal").touch()
                    with self.assertRaises(FileExistsError):
                        dump.download(root, url, "  fake+/=  ")
                finally:
                    server.shutdown()


if __name__ == "__main__":
    unittest.main()
