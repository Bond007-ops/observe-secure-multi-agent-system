# Observe and secure a multi-agent system

This project instruments a GitHub specialist on Google Cloud Agent Runtime and a Salesforce specialist on Cloud Run. It connects their execution traces to the discovery records that power Gemini Enterprise Agent Topology and Security Command Center AI Protection.

## Reproduce the deployment

Use an isolated, billing-enabled Google Cloud project in an organization. You need permission to manage services, registry entries, Cloud Run deployments and IAM bindings. Use Cloud Shell with Bash, Python 3.12, jq, uv and the Google Cloud CLI with alpha and beta commands.

### 1. Prepare the fleet

```bash
cp .env.example .env
# Edit both values in .env and keep it local.
source .env
gcloud config set project "$PROJECT_ID"
bash scripts/01-prepare.sh
```

The script checks the active project, resolves the organization and project number, enables the infrastructure APIs and verifies all nine services in the [observability inventory](config/observability-apis.txt).

Use dedicated development credentials and a private terminal. Run `bash scripts/deploy.sh github` and `bash scripts/deploy.sh salesforce` after the prerequisite APIs are ready. Each command packages a clean copy of one committed app. The GitHub integration uses the repository and organization read capabilities of a temporary personal access token. The Salesforce app uses client credentials and its My Domain host.

The training deployment uses the CLI's environment-variable interface. The arguments and runtime configuration can contain credentials. Keep diagnostics private, use a disposable project and revoke temporary access at the end. For production, prefer managed secret references or Auth Manager. The [source notes](THIRD_PARTY.md) distinguish the deployed applications from the optional Terraform scaffolds.

### 2. Produce trace data

Run `bash scripts/02-traces.sh` after both deployments are ready. The [Cloud Run exporter](agents/salesforce-agent/app/app_utils/telemetry.py) uses the ADK OpenTelemetry integration with cloud tracing enabled. The service account running this revision receives the telemetry writer role. The [GitHub specialist](agents/github-agent/app/app_utils/telemetry.py) uses Agent Runtime instrumentation. Its query uses the base reasoning engine URL and the ADK app name.

In Trace Explorer, filter the last hour for `call_llm` or `agent_run` and inspect child spans. Registry membership establishes inventory. Trace spans provide the evidence for actual requests.
