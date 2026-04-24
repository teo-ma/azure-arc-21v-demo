#!/bin/bash
set -x
exec > /var/log/arc-onboard.log 2>&1

# Wait for network
sleep 20

# Azure VM detection override (required when installing Arc agent on an Azure VM for demo)
export MSFT_ARC_TEST=true
echo 'MSFT_ARC_TEST=true' >> /etc/environment

# Install Azure Connected Machine Agent
wget -q https://aka.ms/azcmagent -O /tmp/install.sh
bash /tmp/install.sh

# Connect to Azure China Arc
MSFT_ARC_TEST=true azcmagent connect \
  --service-principal-id  "__APPID__" \
  --service-principal-secret "__SECRET__" \
  --resource-group        "__RG__" \
  --tenant-id             "__TENANT__" \
  --subscription-id       "__SUB__" \
  --location              "__LOC__" \
  --cloud                 AzureChinaCloud \
  --resource-name         "__MACHINE__" \
  --tags "demo=arc,env=lab,os=linux"

echo "=== azcmagent status ==="
azcmagent show
