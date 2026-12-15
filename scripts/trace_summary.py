"""Read the most recent hour of Cloud Trace, and print counts only."""
from datetime import datetime, timedelta, timezone
import json
import os
import re
import subprocess
from urllib.parse import urlencode
from urllib.request import Request, urlopen


def counts(traces):
    spans = [span.get("name", "").lower() for trace in traces
             for span in trace.get("spans", [])]
    categories = ["call_llm", "agent_run", "invoke_agent", "execute_tool",
                  "search_repositories", "generate_content", "salesforce_agent", "github_agent"]
    return {"traces": len(traces), "spans": len(spans),
            **{key: sum(key in span for span in spans) for key in categories}}


def fetch(project):
    if not re.fullmatch(r"[a-z][a-z0-9-]{4,28}[a-z0-9]", project):
        raise ValueError("Invalid project ID")
    token = subprocess.check_output(["gcloud", "auth", "print-access-token"], text=True).strip()
    now = datetime.now(timezone.utc)
    params = dict(view="COMPLETE", pageSize=100, endTime=now.isoformat(),
                  startTime=(now - timedelta(hours=1)).isoformat())
    traces = []
    while True:
        req = Request(f"https://cloudtrace.googleapis.com/v1/projects/{project}/traces?" +
                      urlencode(params), headers={"Authorization": "Bearer " + token,
                                                  "x-goog-user-project": project})
        with urlopen(req, timeout=30) as reply:
            page = json.load(reply)
        traces.extend(page.get("traces", []))
        if not page.get("nextPageToken"):
            return counts(traces)
        params["pageToken"] = page["nextPageToken"]


if __name__ == "__main__":
    print(json.dumps(fetch(os.environ["PROJECT_ID"]), indent=2))
