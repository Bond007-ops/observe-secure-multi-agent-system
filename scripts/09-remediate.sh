#!/usr/bin/env bash
source "$(dirname "$0")/07-identity.sh"
required=(roles/aiplatform.user roles/logging.logWriter roles/cloudtrace.agent roles/telemetry.tracesWriter)
roles=$(read_roles)
for role in "${required[@]}";do
  if ! grep -Fxq "$role" <<<"$roles"; then
    gcloud projects add-iam-policy-binding "$PROJECT_ID" --role="$role" --member="$member" \
      --condition=None --quiet --format=none
  fi
done
verify_narrow() {
  local role
  for role in "${required[@]}";do
    grep -Fxq "$role" <<<"$1" || { echo "Missing $role" >&2;exit 3; }
  done
}
roles=$(read_roles)
verify_narrow "$roles"
if grep -Fxq roles/editor <<<"$roles";then
  gcloud projects remove-iam-policy-binding "$PROJECT_ID" --role=roles/editor \
    --member="$member" --condition=None --quiet --format=none
fi
roles=$(read_roles)
verify_narrow "$roles"
if grep -Fxq roles/editor <<<"$roles";then echo 'Editor still present' >&2;exit 4;fi
echo "Verified the four required direct bindings and removal of unconditional Editor."
