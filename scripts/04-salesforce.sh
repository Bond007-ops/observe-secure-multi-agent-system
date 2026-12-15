#!/usr/bin/env bash
source "$(dirname "$0")/context.sh"
gcloud beta services identity create --service=discoveryengine.googleapis.com --project="$PROJECT_ID"
gcloud run services add-iam-policy-binding salesforce-agent --project="$PROJECT_ID" --region="$REGION" \
  --role=roles/run.invoker --member="serviceAccount:service-$PROJECT_NUMBER@gcp-sa-discoveryengine.iam.gserviceaccount.com" --quiet --format=none
url=$(gcloud run services describe salesforce-agent --region="$REGION" --project="$PROJECT_ID" --format='value(status.url)')
[[ "$url" =~ ^https://[a-z0-9.-]+\.run\.app$ ]]
# Use an interactive gcloud user login with permission to invoke the private service.
identity=$(gcloud auth print-identity-token)
card=$(curl -fsS -H "Authorization: Bearer $identity" "$url/a2a/app/.well-known/agent-card.json" |
  jq -ec 'select(.name=="salesforce_agent" and (.skills|length)>0 and (.url | endswith("/a2a/app")))')
gcloud alpha agent-registry services create salesforce-agent --location="$REGION" --project="$PROJECT_ID" \
  --display-name=salesforce_agent --agent-spec-type=a2a-agent-card --agent-spec-content="$card" --quiet
