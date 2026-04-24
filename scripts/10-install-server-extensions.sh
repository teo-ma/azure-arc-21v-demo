#!/bin/bash
set -e
source demo/.env

echo "=== Install Azure Monitor Agent (AMA) on Arc Server ==="
az connectedmachine extension create \
  -g "$RG" \
  --machine-name arc-srv-demo01 \
  --name AzureMonitorLinuxAgent \
  --publisher Microsoft.Azure.Monitor \
  --type AzureMonitorLinuxAgent \
  --no-wait -o none
echo "AMA extension submitted"

echo "=== Install OMS (Log Analytics) Agent on Arc Server ==="
SETTINGS=$(printf '{"workspaceId":"%s"}' "$LA_CID")
PROTECTED=$(printf '{"workspaceKey":"%s"}' "$LA_KEY")
az connectedmachine extension create \
  -g "$RG" \
  --machine-name arc-srv-demo01 \
  --name OMSAgentForLinux \
  --publisher Microsoft.EnterpriseCloud.Monitoring \
  --type OmsAgentForLinux \
  --settings "$SETTINGS" \
  --protected-settings "$PROTECTED" \
  --no-wait -o none
echo "OMSAgent extension submitted"

echo "Done."
