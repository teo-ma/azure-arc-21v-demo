#!/bin/bash
set -x
exec > /var/log/arc-k8s-netfix.log 2>&1

echo "=== Configuring K3s registry mirrors (China) ==="
mkdir -p /etc/rancher/k3s
cat > /etc/rancher/k3s/registries.yaml <<'YAML'
mirrors:
  docker.io:
    endpoint:
      - "https://docker.m.daocloud.io"
      - "https://docker.1ms.run"
      - "https://registry.cn-hangzhou.aliyuncs.com"
      - "https://mirror.iscas.ac.cn"
  quay.io:
    endpoint:
      - "https://quay.m.daocloud.io"
  gcr.io:
    endpoint:
      - "https://gcr.m.daocloud.io"
  k8s.gcr.io:
    endpoint:
      - "https://k8s-gcr.m.daocloud.io"
  registry.k8s.io:
    endpoint:
      - "https://k8s.m.daocloud.io"
  mcr.microsoft.com:
    endpoint:
      - "https://mcr.m.daocloud.io"
YAML

echo "=== Restart k3s ==="
systemctl restart k3s
sleep 20

echo "=== Pre-pull pause image via mirror ==="
ctr -n k8s.io images pull docker.m.daocloud.io/rancher/mirrored-pause:3.6 || true
ctr -n k8s.io images tag docker.m.daocloud.io/rancher/mirrored-pause:3.6 docker.io/rancher/mirrored-pause:3.6 || true

echo "=== Delete stuck pods to force recreation ==="
export KUBECONFIG=/etc/rancher/k3s/k3s.yaml
kubectl delete pods --all-namespaces --all --grace-period=0 --force 2>/dev/null || true

echo "=== Wait for node ready + core pods running ==="
for i in $(seq 1 30); do
  sleep 10
  READY=$(kubectl get pods -n kube-system 2>/dev/null | awk 'NR>1 && $3=="Running"' | wc -l)
  TOTAL=$(kubectl get pods -n kube-system 2>/dev/null | awk 'NR>1' | wc -l)
  echo "[$i] kube-system Running=$READY / Total=$TOTAL"
  [ "$READY" -ge 3 ] && break
done
kubectl get pods -A

echo "=== Login and retry Arc connect ==="
az cloud set --name AzureChinaCloud
az login --service-principal -u "__APPID__" -p "__SECRET__" --tenant "__TENANT__"
az account set --subscription "__SUB__"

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
