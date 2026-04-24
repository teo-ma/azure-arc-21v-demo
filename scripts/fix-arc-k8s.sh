#!/bin/bash
set -x
exec > /var/log/arc-k8s-fix.log 2>&1

# Wait network
sleep 5

# Install K3s (with CN mirror for speed)
if ! command -v k3s >/dev/null 2>&1; then
  curl -sfL https://rancher-mirror.rancher.cn/k3s/k3s-install.sh | \
    INSTALL_K3S_MIRROR=cn sh -s - --write-kubeconfig-mode 644
fi

export KUBECONFIG=/etc/rancher/k3s/k3s.yaml
for i in $(seq 1 30); do
  kubectl get nodes 2>/dev/null | grep -q Ready && break
  sleep 5
done
kubectl get nodes

# Install Azure CLI
if ! command -v az >/dev/null 2>&1; then
  curl -sL https://aka.ms/InstallAzureCLIDeb | bash
fi

az cloud set --name AzureChinaCloud
az login --service-principal \
  -u "__APPID__" \
  -p "__SECRET__" \
  --tenant "__TENANT__"
az account set --subscription "__SUB__"
az extension add --name connectedk8s --yes --upgrade

# Onboard to Azure Arc
az connectedk8s connect \
  --name              "__CLUSTER__" \
  --resource-group    "__RG__" \
  --location          "__LOC__" \
  --tags "demo=arc env=lab type=k3s" \
  --kube-config       /etc/rancher/k3s/k3s.yaml \
  --distribution      k3s \
  --infrastructure    generic

az connectedk8s show -n "__CLUSTER__" -g "__RG__" -o table
kubectl get pods -n azure-arc
