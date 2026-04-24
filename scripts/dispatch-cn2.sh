#!/bin/bash
set -e
source ./.env
sed -e "s|__APPID__|$SP_APPID|g" \
    -e "s|__SECRET__|$SP_SECRET|g" \
    -e "s|__TENANT__|$TENANT_ID|g" \
    -e "s|__SUB__|$SUB_ID|g" \
    -e "s|__RG__|$RG|g" \
    -e "s|__CLUSTER__|arc-k3s-demo01|g" \
    ./retry-cn2.sh > ./retry-cn2.rendered.sh
chmod 600 ./retry-cn2.rendered.sh
scp -o StrictHostKeyChecking=no ./retry-cn2.rendered.sh azureuser@${K8S_VM_IP}:/tmp/retry2.sh
ssh -o StrictHostKeyChecking=no azureuser@${K8S_VM_IP} 'sudo nohup bash /tmp/retry2.sh > /tmp/retry2.out 2>&1 < /dev/null & echo dispatched PID=$!'
