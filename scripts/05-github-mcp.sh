#!/usr/bin/env bash
source "$(dirname "$0")/context.sh"
gcloud alpha agent-registry services create github-mcp --location="$REGION" --project="$PROJECT_ID" \
  --display-name=github-mcp --mcp-server-spec-type=no-spec \
  --interfaces="url=https://api.githubcopilot.com/mcp/,protocolBinding=jsonrpc" --quiet
gcloud alpha agent-registry mcp-servers list --location="$REGION" --project="$PROJECT_ID" \
  --format='value(displayName)' | grep -Fx github-mcp
