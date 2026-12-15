# Observe and secure a multi-agent system

This project instruments a GitHub specialist on Google Cloud Agent Runtime and a Salesforce specialist on Cloud Run. It connects their execution traces to the discovery records that power Gemini Enterprise Agent Topology and Security Command Center AI Protection.

## What the deployment proved

A public repository search and a synthetic Salesforce greeting exercised two independent ADK runtimes. Cloud Trace recorded both agents, four `call_llm` spans and a `search_repositories` span during the verification window. The Salesforce agent answered with its broad project role removed. The exercise earned **100/100 across six automated checks**.

```mermaid
flowchart LR
  User[Authenticated client] --> GH[GitHub agent on Agent Runtime]
  User --> SF[Salesforce agent on private Cloud Run]
  GH --> MCP[GitHub MCP server]
  SF -. configured connector .-> CRM[Salesforce Files]
  GH --> Trace[Cloud Trace]
  SF --> Trace
  GH -->|native discovery| Registry[Agent Registry]
  SF -->|A2A card| Registry
  MCP -->|JSON-RPC interface| Registry
  Trace --> Topology[Agent Topology]
  Registry --> Topology
  Registry --> Inventory[AI Protection inventory]
  IAM[Cloud IAM] --> PA[Policy Analyzer]
```

| Evidence | Result |
| --- | --- |
| Discovery | App Hub classified the native workload as an agent. Agent Registry returned both specialists and the GitHub MCP service. |
| Runtime | The private Cloud Run revision was ready and its authenticated A2A card advertised three skills. The GitHub specialist returned `google/adk-python`. |
| Permissions | The runtime account already had project Editor. After remediation, both the direct policy and expanded Policy Analyzer results contained only the four required roles. |
| Tests | 28 Salesforce unit tests, 5 GitHub unit tests and 9 offline workflow tests passed. |

The traffic tests used a public repository and a greeting. They do not establish access to customer files. The topology graph refreshes in batches. The verification uses the underlying inventory and trace records. Organization-level attack simulations were outside this deployment.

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

Use dedicated development credentials and a private terminal. Run `bash scripts/deploy.sh github` and `bash scripts/deploy.sh salesforce` after the prerequisite APIs are ready. Each command packages a clean copy of one committed app. The GitHub client requests read-only MCP operations. Limit the temporary token to a test account and repositories you intend to expose. The classic repo scope itself also permits writes. The Salesforce app uses client credentials and its My Domain host.

The training deployment uses the CLI's environment-variable interface. The arguments and runtime configuration can contain credentials. Keep diagnostics private, use a disposable project and revoke temporary access at the end. For production, prefer managed secret references or Auth Manager. The [source notes](THIRD_PARTY.md) distinguish the deployed applications from the optional Terraform scaffolds.

### 2. Produce trace data

Run `bash scripts/02-traces.sh` after both deployments are ready. The [Cloud Run exporter](agents/salesforce-agent/app/app_utils/telemetry.py) uses the ADK OpenTelemetry integration with cloud tracing enabled. The service account running this revision receives the telemetry writer role. The [GitHub specialist](agents/github-agent/app/app_utils/telemetry.py) uses Agent Runtime instrumentation. Its query uses the base reasoning engine URL and the ADK app name.

In Trace Explorer, filter the last hour for `call_llm` or `agent_run` and inspect child spans. Registry membership establishes inventory. Trace spans provide the evidence for actual requests.

### 3–5. Establish discovery across two runtimes

```bash
bash scripts/03-inventory.sh
bash scripts/04-salesforce.sh
bash scripts/05-github-mcp.sh
bash scripts/03-inventory.sh
```

Allow a few minutes for discovery after deployment. The native agent appears automatically. The private Cloud Run service needs a service-specific invoker binding for Discovery Engine and an authenticated card request. Use a signed-in Google Cloud CLI user with Cloud Run Invoker for the card and smoke test. If Cloud Shell cannot mint an identity token, use a dedicated local CLI configuration for that same project and user. Run each registration once in a fresh project. Existing service IDs should be reviewed before making changes.

### 6. Verify traffic independently of inventory

```bash
python3 scripts/salesforce-smoke.py
python3 scripts/trace_summary.py
```

From Agent Registry, open the GitHub agent and select Topology. Compare the graph with the trace counts for the past hour. Counts can overlap because one span can identify both a tool invocation and its name. The report omits prompts, span labels and resource identifiers. Retry after ingestion if the newest request has not appeared.

### 7–9. Review access, constrain it and check again

Inspect the Security tab in Agent Platform and compare its inventory with the service identity reported by Cloud Run. The scripts target the default compute identity of a **dedicated disposable project**. Other workloads can share that identity. Use a dedicated runtime identity in production and review every dependency before changing IAM.

```bash
bash scripts/07-identity.sh
bash scripts/08-scope.sh
# In a dedicated project only, after reviewing the affected account:
bash scripts/09-remediate.sh
bash scripts/07-identity.sh
bash scripts/08-scope.sh
python3 scripts/salesforce-smoke.py
```

The remediation preserves Vertex AI User, Logs Writer, Cloud Trace Agent and Telemetry Traces Writer. It verifies each unconditional binding before removing Editor and reads the policy again. It never grants Editor to manufacture a finding. Check inherited and conditional access separately. Policy Analyzer can lag behind direct IAM reads.

## Run tests

```bash
# Python standard library, Bash and jq
python3 -m unittest discover -s tests -v
# Run each ADK application in its own dependency environment
(cd agents/github-agent && uv run --frozen --python 3.12 python -m pytest tests/unit -q)
(cd agents/salesforce-agent && uv run --frozen --python 3.12 python -m pytest tests/unit -q)
```

The offline tests use a local CLI fixture to exercise the real remediation script. They cover a mismatched project or identity, a missing grant, stale readback, successful removal and a second run with no changes. Remove the temporary integrations and retire the disposable project after the exercise to avoid ongoing access or charges.
