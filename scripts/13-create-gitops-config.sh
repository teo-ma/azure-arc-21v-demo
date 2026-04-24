#!/bin/bash
# Create a Flux GitOps configuration targeting a simple hello-world repo
# Should be run after flux extension reaches Succeeded state.
set -e
source demo/.env

az k8s-configuration flux create \
  --resource-group "$RG" \
  --cluster-name arc-k3s-demo01 \
  --cluster-type connectedClusters \
  --name gitops-demo \
  --namespace gitops-demo \
  --scope cluster \
  --url https://github.com/Azure/gitops-flux2-kustomize-helm-mt \
  --branch main \
  --interval 1m \
  --kustomization name=infra path=./infrastructure prune=true \
  --kustomization name=apps path=./apps/staging prune=true dependsOn=["infra"] \
  --no-wait \
  -o none

echo "=== flux config submitted ==="
az k8s-configuration flux list -g $RG -c arc-k3s-demo01 --cluster-type connectedClusters -o table 2>&1 | tail -10
