#!/bin/bash
source demo/.env
az group delete -n "$RG" --yes --no-wait
echo "RG delete submitted (async)."
az ad sp delete --id "$SP_APPID" && echo "SP deleted."
rm -f ~/.ssh/known_hosts.gc 2>/dev/null
echo "Cleanup complete."
