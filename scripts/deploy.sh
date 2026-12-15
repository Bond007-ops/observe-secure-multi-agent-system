#!/usr/bin/env bash
source "$(dirname "$0")/context.sh"
umask 077
target=${1:?Choose github or salesforce}
case "$target" in github|salesforce) ;; *) exit 2;; esac
build=$(mktemp -d)
trap 'rm -rf "$build"' EXIT
git -C "$ROOT" archive "HEAD:agents/$target-agent" | tar -C "$build" -xf -
cd "$build"
git init -q
git add app pyproject.toml README.md Dockerfile agents-cli-manifest.yaml uv.lock .dockerignore .gcloudignore
args=(--project="$PROJECT_ID" --region="$REGION" --no-confirm-project)
settings="GOOGLE_CLOUD_LOCATION=global,GOOGLE_GENAI_USE_VERTEXAI=True,MODEL=gemini-3.5-flash"
if [[ "$target" = github ]];then
  sa="service-$PROJECT_NUMBER@gcp-sa-aiplatform-re.iam.gserviceaccount.com"
  for role in aiplatform.user logging.logWriter cloudtrace.agent;do
    gcloud projects add-iam-policy-binding "$PROJECT_ID" --member="serviceAccount:$sa" \
      --role="roles/$role" --condition=None --quiet --format=none
  done
  read -rsp 'Temporary GitHub access token: ' gh_input;echo
  [[ -n "$gh_input" && "$gh_input" != *,* ]]
  settings+=",GITHUB_PERSONAL_ACCESS_TOKEN=$gh_input,GITHUB_MCP_URL=https://api.githubcopilot.com/mcp/"
else
  read -rp 'Salesforce My Domain host: ' domain
  read -rsp 'Connected app identifier: ' client;echo
  read -rsp 'Connected app secret: ' secret;echo
  [[ "$domain" =~ ^[a-zA-Z0-9.-]+\.my\.salesforce\.com$ && -n "$client" && -n "$secret" && "$client$secret" != *,* ]]
  settings+=",SALESFORCE_DOMAIN=$domain,SALESFORCE_CLIENT_ID=$client,SALESFORCE_CLIENT_SECRET=$secret"
  args+=(--max-instances=4)
fi
# Dedicated training environment only. Do not stream deployment diagnostics to shared logs.
if ! agents-cli deploy "${args[@]}" --update-env-vars "$settings" >"$build/deploy.log" 2>&1;then
  echo 'Deployment failed. Check the build and runtime logs in the isolated project.' >&2
  exit 1
fi
printf 'Deployment finished for %s. Verify readiness before registration.\n' "$target"
