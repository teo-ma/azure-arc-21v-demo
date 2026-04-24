#!/bin/bash
set -x
exec >> /var/log/arc-k8s-netfix.log 2>&1
echo "=== RETRY at $(date) ==="
az cloud set --name AzureChinaCloud
az login --service-principal -u "__APPID__" -p "__SECRET__" --tenant "__TENANT__"
az account set --subscription "__SUB__"
az connectedk8s connect \
  -n "__CLUSTER__" -g "__RG__" -l "__LOC__" \
  --kube-config /etc/rancher/k3s/k3s.yaml \
  --distribution k3s --infrastructure generic --yes
az connectedk8s show -n "__CLUSTER__" -g "__RG__" -o table
kubectl get pods -n azure-arc
