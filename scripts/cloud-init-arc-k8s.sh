#!/bin/bash
set -x
exec > /var/log/arc-k8s.log 2>&1

sleep 20

# 1) Install K3s (lightweight Kubernetes, simulates customer edge cluster)
curl -sfL https://rancher-mirror.rancher.cn/k3s/k3s-install.sh | \
  INSTALL_K3S_MIRROR=cn sh -s - --write-kubeconfig-mode 644

# Wait for k3s to be ready
for i in $(seq 1 30); do
  if kubectl get nodes 2>/dev/null | grep -q Ready; then break; fi
  sleep 5
done

export KUBECONFIG=/etc/rancher/k3s/k3s.yaml
kubectl get nodes

# 2) Install Azure CLI (China mirror) + connectedk8s extension
curl -sL https://aka.ms/InstallAzureCLIDeb | bash

az cloud set --name AzureChinaCloud
az login --service-principal \
  -u "__APPID__" \
  -p "__SECRET__" \
  --tenant "__TENANT__"

az account set --subscription "__SUB__"

az extension add --name connectedk8s --yes

# 3) Onboard the K3s cluster to Azure Arc
az connectedk8s connect \
  --name              "__CLUSTER__" \
  --resource-group    "__RG__" \
  --location          "__LOC__" \
  --tags "demo=arc env=lab type=k3s" \
  --kube-config       /etc/rancher/k3s/k3s.yaml \
  --distribution      k3s \
  --infrastructure    azure

echo "=== Arc K8s onboarded ==="
az connectedk8s show -n "__CLUSTER__" -g "__RG__" -o table
kubectl get pods -n azure-arc
