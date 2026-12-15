#!/usr/bin/env bash
source "$(dirname "$0")/context.sh"
sf=$(gcloud run services describe salesforce-agent --project="$PROJECT_ID" --region="$REGION" --format='value(spec.template.spec.serviceAccountName)')
[[ "$sf" == "$PROJECT_NUMBER-compute@developer.gserviceaccount.com" ]] || { echo 'Check the service identity';exit 2; }
gcloud projects add-iam-policy-binding "$PROJECT_ID" --member="serviceAccount:$sf" \
  --role=roles/telemetry.tracesWriter --condition=None --quiet --format=none
api="https://$REGION-aiplatform.googleapis.com/v1"
engine=$(curl -fsS -H "Authorization: Bearer $(gcloud auth print-access-token)" \
  "$api/projects/$PROJECT_ID/locations/$REGION/reasoningEngines" | jq -er '
   [.reasoningEngines[]|select(.displayName=="github-agent" or .displayName=="github_agent")]|if length==1 then .[0].name else error("Expected one agent") end')
[[ "$engine" == projects/"$PROJECT_NUMBER"/locations/"$REGION"/reasoningEngines/* ]]
agents-cli run --url "$api/$engine" --mode adk --app-name app \
  "Use repository search to find the public google/adk-python repository and return its full name only."
