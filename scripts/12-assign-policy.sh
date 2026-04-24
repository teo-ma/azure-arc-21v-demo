#!/bin/bash
# Assign Azure Built-in Policy "Azure Monitor Agent should be installed on your Linux Arc machines" in Audit mode
set -e
source demo/.env

# Built-in policy "[Preview]: Azure Monitor Agent should be installed on your Linux Arc-enabled machines"
# Policy def id:
# "Linux Arc-enabled machines should have Azure Monitor Agent installed" (AuditIfNotExists)
POLICY_DEF_ID="f17d891d-ff20-46f2-bad3-9e0a5403a4d3"

az policy assignment create \
  --name arc-ama-audit-demo \
  --display-name "Arc Linux servers should have AMA (Demo)" \
  --scope "/subscriptions/$SUB_ID/resourceGroups/$RG" \
  --policy "$POLICY_DEF_ID" \
  -o table 2>&1 | tail -10

echo ""
echo "=== Assignments ==="
az policy assignment list --scope "/subscriptions/$SUB_ID/resourceGroups/$RG" --query "[].{name:name, displayName:displayName}" -o table 2>&1 | tail -10
