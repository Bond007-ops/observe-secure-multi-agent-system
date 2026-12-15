"""Invoke only the deployed specialist with a synthetic greeting."""
import json
import os
import re
import subprocess
import uuid
from urllib.request import Request, urlopen


def invoke():
    project, region = os.environ["PROJECT_ID"], os.environ["REGION"]
    base = subprocess.check_output([
        "gcloud", "run", "services", "describe", "salesforce-agent",
        "--region", region, "--project", project, "--format=value(status.url)"
    ], text=True).strip()
    if not re.fullmatch(r"https://[a-z0-9.-]+\.run\.app", base):
        raise ValueError("Expected the private Cloud Run URL")
    identity = subprocess.check_output(
        ["gcloud", "auth", "print-identity-token"], text=True
    ).strip()
    session = uuid.uuid4().hex

    def send(path, payload):
        req = Request(base + path, data=json.dumps(payload).encode(), headers={
            "Authorization": "Bearer " + identity, "Content-Type": "application/json"
        })
        with urlopen(req, timeout=60) as reply:
            return json.load(reply)

    send("/".join(["", "apps", "app", "users", "synthetic", "sessions", session]), {})
    events = send("/run", {
        "appName": "app", "userId": "synthetic", "sessionId": session,
        "newMessage": {"role": "user", "parts": [
            {"text": "Introduce yourself in one sentence. Do not call tools or look up records."}
        ]}
    })
    if not any(part.get("text") for event in events
               for part in (event.get("content") or {}).get("parts", [])):
        raise RuntimeError("Missing response")
    print("Private agent responded. No response content printed.")


if __name__ == "__main__":
    invoke()
