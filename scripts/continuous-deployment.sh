
#!/bin/bash

set -euo pipefail

REPO="ramakrishnanallaganchuram-hash/AccuKnox-DevOps-Trainee-Assessment"
IMAGE="nramakrishna/wisecow"
NAMESPACE="accuknox"
DEPLOYMENT="wisecow-deployment"
CONTAINER="wisecow"

echo "Checking latest successful CI build..."

COMMIT_SHA=$(curl -fsS --max-time 30 \
  "https://api.github.com/repos/${REPO}/actions/workflows/ci-cd.yaml/runs?branch=main&status=success&event=push&per_page=1" |
  python3 -c 'import sys,json; runs=json.load(sys.stdin)["workflow_runs"]; print(runs[0]["head_sha"] if runs else "")')

if [[ ! "$COMMIT_SHA" =~ ^[a-f0-9]{40}$ ]]; then
    echo "No valid successful build found."
    exit 1
fi

NEW_IMAGE="${IMAGE}:${COMMIT_SHA}"

CURRENT_IMAGE=$(kubectl --context=minikube \
    get deployment "$DEPLOYMENT" \
    -n "$NAMESPACE" \
    -o jsonpath='{.spec.template.spec.containers[?(@.name=="wisecow")].image}')

echo "Current image: $CURRENT_IMAGE"
echo "Latest image:  $NEW_IMAGE"

if [ "$CURRENT_IMAGE" = "$NEW_IMAGE" ]; then
    echo "Application is already up to date."
    exit 0
fi

echo "Verifying Docker image..."
docker manifest inspect "$NEW_IMAGE" > /dev/null

echo "Deploying new image..."

kubectl --context=minikube set image \
    deployment/"$DEPLOYMENT" \
    "$CONTAINER=$NEW_IMAGE" \
    -n "$NAMESPACE"

kubectl --context=minikube rollout status \
    deployment/"$DEPLOYMENT" \
    -n "$NAMESPACE" \
    --timeout=180s

echo "Deployment completed successfully!"
