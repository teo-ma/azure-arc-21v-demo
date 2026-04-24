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
    ./retry-connect.sh > ./retry-connect.rendered.sh
chmod 600 ./retry-connect.rendered.sh
scp -o StrictHostKeyChecking=no ./retry-connect.rendered.sh azureuser@${K8S_VM_IP}:/tmp/retry.sh
ssh -o StrictHostKeyChecking=no azureuser@${K8S_VM_IP} 'sudo nohup bash /tmp/retry.sh > /tmp/retry.out 2>&1 < /dev/null & echo dispatched PID=$!'
