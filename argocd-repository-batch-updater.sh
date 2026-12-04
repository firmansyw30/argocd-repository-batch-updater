#!/bin/bash
set -euo pipefail

echo "Updating Argo CD repository manifest.."
# Check the old url and new url, make sure it correct (it works both for SSH and HTTPS format)
OLD_URL="git@bitbucket.org:<your-org>/your-argocd-manifest-repo.git" 
NEW_URL="git@ssh.bitbucket.org:<your-org>/your-argocd-manifest-repo.git"

# 1. Fetch all matching app names in ONE single kubectl call
echo "Finding applications using $OLD_URL..."
APPS=$(kubectl get applications -n argocd -o json | jq -r --arg old "$OLD_URL" '
  .items[] | select(.spec.source.repoURL == $old) | .metadata.name
')

if [ -z "$APPS" ]; then
  echo "No remaining applications found with $OLD_URL."
  exit 0
fi

echo "Found $(echo "$APPS" | wc -l) applications to update:"
echo "$APPS"
echo "----------------------------------------"

# 2. Patch all matching apps in parallel (10 concurrent workers) using kubectl patch
echo "$APPS" | xargs -P 10 -I {} bash -c '
  echo "Updating {}..."
  kubectl patch application "{}" -n argocd --type merge \
    -p "{\"spec\":{\"source\":{\"repoURL\":\"'"$NEW_URL"'\"}}}" >/dev/null
'

echo "Done! All matching applications updated."
