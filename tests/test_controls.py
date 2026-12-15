"""Offline checks for telemetry summaries and the actual IAM shell workflow."""
import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

from scripts.trace_summary import counts, fetch

ROOT = Path(__file__).resolve().parents[1]


class TraceTests(unittest.TestCase):
    def test_empty(self):
        self.assertEqual(counts([])["spans"], 0)

    def test_filtered(self):
        stats = counts([{"spans": [{"name": "call_llm", "labels": {"prompt": "private"}},
                                  {"name": "execute_tool search_repositories"}]}, {}])
        self.assertEqual((stats["traces"], stats["spans"], stats["call_llm"]), (2, 2, 1))
        self.assertEqual(stats["search_repositories"], 1)
        self.assertNotIn("private", json.dumps(stats))

    def test_invalid_scope(self):
        with self.assertRaises(ValueError):
            fetch("../other")


STUB = """#!/usr/bin/env bash
set -eu
case "$1 $2" in
 'config get-value') echo "$ACTIVE";;
 'projects describe') echo 123456;;
 'projects get-ancestors') echo '[{"type":"organization","id":"98765"}]';;
 'run services') echo "$IDENTITY";;
 'projects get-iam-policy') cat "$POLICY";;
 'projects add-iam-policy-binding'|'projects remove-iam-policy-binding')
   echo "$2" >> "$WRITES"
   [[ "$2" != remove-iam-policy-binding || "$*" == *--role=roles/editor* ]] || exit 10
   if [[ "$2" == remove-iam-policy-binding && "$STICKY" == no ]]; then
     jq 'del(.bindings[] | select(.role=="roles/editor"))' "$POLICY" > "$POLICY.next"
     mv "$POLICY.next" "$POLICY"
   fi;;
 *) exit 1;;
esac
"""


class ScopeTests(unittest.TestCase):
    def run_case(self, *, active="example-project", identity=None, editor=True,
                 sticky=False, missing=False):
        with tempfile.TemporaryDirectory() as area:
            d = Path(area)
            stub = d / "gcloud"
            stub.write_text(STUB)
            stub.chmod(0o700)
            sa = "123456-compute@developer.gserviceaccount.com"
            roles = ["aiplatform.user", "cloudtrace.agent", "logging.logWriter"]
            if not missing:
                roles.append("telemetry.tracesWriter")
            if editor:
                roles.append("editor")
            policy = {"bindings": [{"role": "roles/" + r, "members": ["serviceAccount:" + sa]}
                                   for r in roles]}
            (d / "policy").write_text(json.dumps(policy))
            (d / "writes").touch()
            env = dict(os.environ, HOME=area, PROJECT_ID="example-project", REGION="us-central1",
                       ACTIVE=active, IDENTITY=identity or sa, POLICY=str(d / "policy"),
                       WRITES=str(d / "writes"), STICKY="yes" if sticky else "no",
                       PATH=area + os.pathsep + os.environ["PATH"])
            result = subprocess.run(["bash", "scripts/09-remediate.sh"], cwd=ROOT, env=env,
                                    capture_output=True, text=True, timeout=20)
            return result.returncode, (d / "writes").read_text().splitlines()

    def test_exact_removal(self):
        self.assertEqual(self.run_case(), (0, ["remove-iam-policy-binding"]))

    def test_already_fixed(self):
        self.assertEqual(self.run_case(editor=False), (0, []))

    def test_wrong_service(self):
        self.assertEqual(self.run_case(identity="unexpected"), (2, []))

    def test_wrong_project(self):
        self.assertEqual(self.run_case(active="other-project"), (1, []))

    def test_failed_readback(self):
        self.assertEqual(self.run_case(sticky=True)[0], 4)

    def test_missing_grant_blocks_removal(self):
        self.assertEqual(self.run_case(missing=True), (3, ["add-iam-policy-binding"]))
