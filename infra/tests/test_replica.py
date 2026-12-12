import http.server
import os
from pathlib import Path
import subprocess
import tempfile
import threading
import unittest


class ReplicaTest(unittest.TestCase):
    def test_aws_dualstack_endpoint(self):
        with tempfile.TemporaryDirectory() as staging:
            work = Path(staging)
            source = Path("infra/terraform/outputs.tf").read_text()
            settings = source[source.index("locals {"):source.index('output "host_env"')]
            for key, value in {
                "var.aws_region": "us-west-2", "aws_s3_bucket.backups.bucket": "nba-test",
                "aws_ebs_volume.sqlite.id": "vol-123", "local.secret_prefix": "/nba/test",
                "local.backup_metrics": "nba/test",
            }.items():
                settings = settings.replace("${" + key + "}", value)
            (work / "main.tf").write_text(settings + 'output "host_env" { value = local.host_env }\n')
            subprocess.run(["terraform", "apply", "-auto-approve", "-input=false"], cwd=work,
                           check=True, stdout=subprocess.DEVNULL)
            host = subprocess.check_output(["terraform", "output", "-raw", "host_env"], cwd=work, text=True)
            env = {**os.environ, "AWS_ACCESS_KEY_ID": "fixture", "AWS_SECRET_ACCESS_KEY": "fixture",
                   "AWS_CONFIG_FILE": "/dev/null", "AWS_SHARED_CREDENTIALS_FILE": "/dev/null",
                   "AWS_MAX_ATTEMPTS": "1", "NO_PROXY": "", "no_proxy": ""}
            for line in host.splitlines():
                key, value = line.split("=", 1)
                env[key] = value.strip("'")
            script = Path("infra/host/ops.sh").read_text()
            config = script[script.index("replica_config()"):script.index("persist()")]
            database = str(work / "missing.db")
            yaml = subprocess.check_output(["bash", "-ec", config + 'replica_config "$1" fixture', "bash", database],
                                           env=env)
            (work / "replica.yml").write_bytes(yaml)
            requested = []

            class Proxy(http.server.BaseHTTPRequestHandler):
                def do_CONNECT(self):
                    requested.append(self.path)
                    self.send_error(403)

            with http.server.HTTPServer(("127.0.0.1", 0), Proxy) as server:
                threading.Thread(target=server.serve_forever, daemon=True).start()
                env["HTTPS_PROXY"] = env["https_proxy"] = f"http://127.0.0.1:{server.server_port}"
                try:
                    result = subprocess.run([env["LITESTREAM_BINARY"], "restore", "-config", "replica.yml",
                                             "-o", "restored.db", database], cwd=work, env=env,
                                            timeout=30, capture_output=True, text=True)
                    self.assertIn("s3.dualstack.us-west-2.amazonaws.com:443", requested, result.stderr)
                finally:
                    server.shutdown()


if __name__ == "__main__":
    unittest.main()
