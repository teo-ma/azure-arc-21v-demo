#!/bin/bash
set -x
exec > /var/log/arc-fix.log 2>&1

# Add Microsoft repo and install azcmagent directly (bypass install.sh Azure VM check)
curl -sSL -o /tmp/ms.deb https://packages.microsoft.com/config/ubuntu/22.04/packages-microsoft-prod.deb
dpkg -i /tmp/ms.deb
apt-get update -y
apt-get install -y azcmagent

export MSFT_ARC_TEST=true
echo 'MSFT_ARC_TEST=true' >> /etc/environment

# Wait a moment for service to initialize
sleep 5
systemctl start himds || true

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

azcmagent show
