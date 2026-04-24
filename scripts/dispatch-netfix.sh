#!/bin/bash
set -e
source ./.env
sed -e "s|__APPID__|$SP_APPID|g" \
    -e "s|__SECRET__|$SP_SECRET|g" \
    -e "s|__TENANT__|$TENANT_ID|g" \
    -e "s|__SUB__|$SUB_ID|g" \
    -e "s|__RG__|$RG|g" \
    -e "s|__LOC__|$LOC|g" \
    -e "s|__CLUSTER__|arc-k3s-demo01|g" \
    ./fix-arc-k8s-network.sh > ./fix-arc-k8s-network.rendered.sh
chmod 600 ./fix-arc-k8s-network.rendered.sh
scp -o StrictHostKeyChecking=no ./fix-arc-k8s-network.rendered.sh azureuser@${K8S_VM_IP}:/tmp/netfix.sh
ssh -o StrictHostKeyChecking=no azureuser@${K8S_VM_IP} 'sudo nohup bash /tmp/netfix.sh > /tmp/netfix.out 2>&1 < /dev/null & echo dispatched PID=$!'
