#!/usr/bin/env bash
source "$(dirname "$0")/07-identity.sh"
gcloud asset analyze-iam-policy --project="$PROJECT_ID" --identity="$member" --expand-resources --format=json |
  jq '[.[] | {role:.policy.binding.role, groups:(.ACLs | length), resources:([.ACLs[]?.resources[]?] | unique | length)}]'
