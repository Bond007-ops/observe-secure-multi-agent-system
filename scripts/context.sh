#!/usr/bin/env bash
set -euo pipefail
set +x
: "${PROJECT_ID:?Select your isolated project}"
: "${REGION:?Choose the same region as the fleet}"
[[ "$PROJECT_ID" =~ ^[a-z][a-z0-9-]{4,28}[a-z0-9]$ && "$REGION" =~ ^[a-z]+-[a-z]+[0-9]+$ ]]
test "$(gcloud config get-value project 2>/dev/null)" = "$PROJECT_ID" || { echo 'Unexpected active project' >&2; exit 1; }
export GOOGLE_CLOUD_PROJECT="$PROJECT_ID" LOCATION="$REGION"
export PATH="$HOME/.local/bin:$PATH"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROJECT_NUMBER=$(gcloud projects describe "$PROJECT_ID" --format='value(projectNumber)')
ORGANIZATION_ID=$(gcloud projects get-ancestors "$PROJECT_ID" --format=json | jq -er '.[]|select(.type=="organization")|.id')
[[ "$PROJECT_NUMBER" =~ ^[0-9]+$ && "$ORGANIZATION_ID" =~ ^[0-9]+$ ]]
export PROJECT_NUMBER ORGANIZATION_ID ROOT
