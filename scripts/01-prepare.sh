#!/usr/bin/env bash
source "$(dirname "$0")/context.sh"
mapfile -t inventory < "$ROOT/config/observability-apis.txt"
gcloud services enable "${inventory[@]}" aiplatform.googleapis.com run.googleapis.com \
  artifactregistry.googleapis.com cloudbuild.googleapis.com discoveryengine.googleapis.com \
  iam.googleapis.com iamcredentials.googleapis.com --project="$PROJECT_ID"
enabled=$(gcloud services list --enabled --project="$PROJECT_ID" --format='value(config.name)')
for api in "${inventory[@]}"; do grep -Fxq "$api" <<<"$enabled"; done
echo "Verified ${#inventory[@]} observability and discovery APIs."
gcloud beta services identity create --service=aiplatform.googleapis.com --project="$PROJECT_ID"
uv tool install google-agents-cli==1.0.0
agents-cli info
