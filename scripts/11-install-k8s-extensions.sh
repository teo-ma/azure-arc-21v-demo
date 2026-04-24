#!/bin/bash
set -e
source demo/.env

echo "=== Install Container Insights on Arc K8s ==="
az k8s-extension create \
  --cluster-name arc-k3s-demo01 \
  --cluster-type connectedClusters \
  --resource-group "$RG" \
  --extension-type Microsoft.AzureMonitor.Containers \
  --name azuremonitor-containers \
  --configuration-settings logAnalyticsWorkspaceResourceID=$LA_ID \
  --no-wait \
  -o none
echo "Container Insights extension install submitted"

echo "=== Install Flux (GitOps) on Arc K8s ==="
az k8s-extension create \
  --cluster-name arc-k3s-demo01 \
  --cluster-type connectedClusters \
  --resource-group "$RG" \
  --extension-type microsoft.flux \
  --name flux \
  --no-wait \
  -o none
echo "Flux extension install submitted"

echo ""
echo "=== List extensions ==="
az k8s-extension list -c arc-k3s-demo01 -g "$RG" --cluster-type connectedClusters -o table 2>/dev/null || true
