#!/usr/bin/env bash
# ============================================================================
# setup.sh — Verify Azure Cloud Dev Environment
# Run this at the start of any new Codespace session.
# ============================================================================

set -euo pipefail

# --- Constants (must match devcontainer.json / CLAUDE.md) ---
EXPECTED_SUBSCRIPTION="[YOUR SUBSCRIPTION ID]"
EXPECTED_RESOURCE_GROUP="[YOUR RG NAME]"
EXPECTED_LOCATION="[YOUR REGION]"
SQL_SERVER="[YOUR SQL SERVER NAME]"
SQL_POOL="[YOUR POOL NAME]"
COSMOS_ACCOUNT="[YOUR COSMOS ACCOUNT NAME]"

# --- Colours ---
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No colour

error() { echo -e "${RED}ERROR: $*${NC}" >&2; exit 1; }
warn()  { echo -e "${YELLOW}WARNING: $*${NC}"; }
ok()    { echo -e "${GREEN}$*${NC}"; }

# --- 1. Check az CLI ---
echo "Checking Azure CLI..."
if ! command -v az &>/dev/null; then
  error "Azure CLI (az) is not installed. Please install it first."
fi
ok "  az CLI found: $(az version --query '\"azure-cli\"' -o tsv)"

# --- 2. Check logged in ---
echo "Checking Azure login status..."
CURRENT_ACCOUNT=$(az account show 2>/dev/null || true)
if [ -z "$CURRENT_ACCOUNT" ]; then
  error "Not logged in to Azure. Run 'az login --use-device-code' first."
fi
ok "  Logged in."

# --- 3. Verify subscription ---
echo "Verifying subscription..."
CURRENT_SUB=$(az account show --query id -o tsv)
if [ "$CURRENT_SUB" != "$EXPECTED_SUBSCRIPTION" ]; then
  error "Subscription mismatch.\n  Current:  $CURRENT_SUB\n  Expected: $EXPECTED_SUBSCRIPTION\n  Run: az account set --subscription $EXPECTED_SUBSCRIPTION"
fi
ok "  Subscription OK: $EXPECTED_SUBSCRIPTION"

# --- 4. Verify resource group ---
echo "Verifying resource group..."
RG_EXISTS=$(az group exists --name "$EXPECTED_RESOURCE_GROUP" --subscription "$EXPECTED_SUBSCRIPTION")
if [ "$RG_EXISTS" != "true" ]; then
  error "Resource group '$EXPECTED_RESOURCE_GROUP' does not exist in subscription."
fi
RG_LOCATION=$(az group show --name "$EXPECTED_RESOURCE_GROUP" --subscription "$EXPECTED_SUBSCRIPTION" --query location -o tsv)
if [ "$RG_LOCATION" != "$EXPECTED_LOCATION" ]; then
  warn "Resource group location is '$RG_LOCATION', expected '$EXPECTED_LOCATION'."
fi
ok "  Resource group OK: $EXPECTED_RESOURCE_GROUP ($RG_LOCATION)"

# --- 5. List resources in RG ---
echo ""
echo "=== Resources in $EXPECTED_RESOURCE_GROUP ==="
az resource list \
  --resource-group "$EXPECTED_RESOURCE_GROUP" \
  --subscription "$EXPECTED_SUBSCRIPTION" \
  --output table

# --- 6. List SQL databases in elastic pool ---
echo ""
echo "=== SQL Databases in pool $SQL_POOL ==="
az sql elastic-pool list-dbs \
  --resource-group "$EXPECTED_RESOURCE_GROUP" \
  --server "$SQL_SERVER" \
  --name "$SQL_POOL" \
  --subscription "$EXPECTED_SUBSCRIPTION" \
  --output table 2>/dev/null || warn "Could not list SQL pool databases. Check server/pool names."

# --- 7. List Cosmos databases ---
echo ""
echo "=== Cosmos Databases in account $COSMOS_ACCOUNT ==="
az cosmosdb sql database list \
  --account-name "$COSMOS_ACCOUNT" \
  --resource-group "$EXPECTED_RESOURCE_GROUP" \
  --subscription "$EXPECTED_SUBSCRIPTION" \
  --output table 2>/dev/null || warn "Could not list Cosmos databases. Check account name."

# --- Done ---
echo ""
ok "================================================="
ok "  Environment verified and ready."
ok "================================================="
