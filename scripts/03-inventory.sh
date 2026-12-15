#!/usr/bin/env bash
source "$(dirname "$0")/context.sh"
gcloud alpha agent-registry agents list --project="$PROJECT_ID" --location="$REGION" --format='table(displayName)'
curl -fsS -H "Authorization: Bearer $(gcloud auth print-access-token)" \
  "https://apphub.googleapis.com/v1/projects/$PROJECT_ID/locations/$REGION/discoveredWorkloads" |
  jq '[.discoveredWorkloads[]? | .workloadProperties.functionalType.type] | group_by(.) | map({type:.[0], count:length})'
