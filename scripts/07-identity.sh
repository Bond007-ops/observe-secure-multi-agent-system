#!/usr/bin/env bash
source "$(dirname "${BASH_SOURCE[0]}")/context.sh"
sf=$(gcloud run services describe salesforce-agent --project="$PROJECT_ID" --region="$REGION" --format='value(spec.template.spec.serviceAccountName)')
[[ "$sf" == "$PROJECT_NUMBER-compute@developer.gserviceaccount.com" ]] || { echo 'Unexpected runtime identity' >&2;exit 2; }
member="serviceAccount:$sf"
read_roles() {
  gcloud projects get-iam-policy "$PROJECT_ID" --format=json |
    jq -r --arg member "$member" '.bindings[] | select(.members | index($member)) | select(.condition == null) | .role' | sort -u
}
if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then read_roles;fi
