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
