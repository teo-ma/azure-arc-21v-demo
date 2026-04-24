#!/bin/bash
set -x
exec >> /var/log/arc-k8s-fix.log 2>&1

az cloud set --name AzureChinaCloud
az login --service-principal -u "__APPID__" -p "__SECRET__" --tenant "__TENANT__"
az account set --subscription "__SUB__"

# Pre-pull the onboarding helm chart images to avoid pre-check timeout
for img in mcr.microsoft.com/azurearck8s/batch1/stable/config-agent:1.31.2 \
           mcr.microsoft.com/azurearck8s/batch1/stable/controller-manager:1.31.2 \
           mcr.microsoft.com/azurearck8s/batch1/stable/cluster-metadata-operator:1.31.2 \
           mcr.microsoft.com/azurearck8s/batch1/stable/flux-logs-agent:1.31.2 \
           mcr.microsoft.com/azurearck8s/batch1/stable/metrics-agent:1.31.2 \
           mcr.microsoft.com/azurearck8s/batch1/stable/kube-aad-proxy:1.31.2 \
           mcr.microsoft.com/azurearck8s/batch1/stable/clusterconnect-agent:1.31.2 \
           mcr.microsoft.com/azurearck8s/batch1/stable/resource-sync-agent:1.31.2 ; do
  ctr -n k8s.io images pull $img || true
done

# Retry connect — images now cached, precheck should proceed
az connectedk8s connect \
  -n "__CLUSTER__" \
  -g "__RG__" \
  -l "__LOC__" \
  --kube-config /etc/rancher/k3s/k3s.yaml \
  --distribution k3s \
  --infrastructure generic \
  --yes

az connectedk8s show -n "__CLUSTER__" -g "__RG__" -o table
kubectl get pods -n azure-arc
