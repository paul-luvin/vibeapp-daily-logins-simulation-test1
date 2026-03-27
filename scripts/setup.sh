#!/usr/bin/env bash
# ============================================================
# setup.sh — Environment verification script
# Run at the start of any new Codespace session to confirm
# everything is wired up correctly.
#
# Usage: bash scripts/setup.sh
# ============================================================

set -euo pipefail

# ---- Configuration (must match devcontainer.json / Makefile) ----
EXPECTED_SUBSCRIPTION_ID="${AZURE_SUBSCRIPTION_ID:-[FILL IN]}"
EXPECTED_RESOURCE_GROUP="${AZURE_RESOURCE_GROUP:-[FILL IN]}"
SQL_SERVER="${AZURE_SQL_SERVER:-[FILL IN]}"
SQL_POOL="${AZURE_SQL_POOL:-[FILL IN]}"
COSMOS_ACCOUNT="${AZURE_COSMOS_ACCOUNT:-[FILL IN]}"
# -----------------------------------------------------------------

# ---- Colour helpers ---------------------------------------------
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BOLD='\033[1m'
RESET='\033[0m'

ok()   { echo -e "${GREEN}  [OK]${RESET} $*"; }
fail() { echo -e "${RED}  [ERROR]${RESET} $*"; }
info() { echo -e "${YELLOW}  [INFO]${RESET} $*"; }
header() { echo -e "\n${BOLD}=== $* ===${RESET}"; }
# -----------------------------------------------------------------

ERRORS=0

header "1. Checking Azure CLI installation"
if ! command -v az &>/dev/null; then
  fail "Azure CLI (az) is not installed or not on PATH."
  echo "  Install it with: curl -sL https://aka.ms/InstallAzureCLIDeb | sudo bash"
  exit 1
fi
AZ_VERSION=$(az version --query '"azure-cli"' --output tsv 2>/dev/null)
ok "Azure CLI found: v${AZ_VERSION}"

header "2. Checking Azure login state"
SIGNED_IN_USER=$(az account show --query user.name --output tsv 2>/dev/null || true)
if [ -z "$SIGNED_IN_USER" ]; then
  fail "Not logged in to Azure. Run: az login --use-device-code"
  exit 1
fi
ok "Logged in as: ${SIGNED_IN_USER}"

header "3. Verifying subscription"
CURRENT_SUB=$(az account show --query id --output tsv 2>/dev/null)
if [ "$CURRENT_SUB" != "$EXPECTED_SUBSCRIPTION_ID" ]; then
  fail "Subscription mismatch!"
  echo -e "  Expected : ${RED}${EXPECTED_SUBSCRIPTION_ID}${RESET}"
  echo -e "  Current  : ${RED}${CURRENT_SUB}${RESET}"
  echo "  Fix: az account set --subscription ${EXPECTED_SUBSCRIPTION_ID}"
  ERRORS=$((ERRORS + 1))
else
  ok "Subscription: ${CURRENT_SUB}"
fi

header "4. Verifying resource group"
RG_STATE=$(az group show \
  --name "$EXPECTED_RESOURCE_GROUP" \
  --subscription "$EXPECTED_SUBSCRIPTION_ID" \
  --query properties.provisioningState \
  --output tsv 2>/dev/null || true)

if [ "$RG_STATE" != "Succeeded" ]; then
  fail "Resource group '${EXPECTED_RESOURCE_GROUP}' not found or not healthy."
  echo "  State returned: '${RG_STATE}'"
  echo "  Check your AZURE_RESOURCE_GROUP value and subscription access."
  ERRORS=$((ERRORS + 1))
else
  ok "Resource group '${EXPECTED_RESOURCE_GROUP}' exists and is healthy."
fi

header "5. Listing resources in resource group"
if [ "$ERRORS" -eq 0 ]; then
  echo ""
  az resource list \
    --resource-group "$EXPECTED_RESOURCE_GROUP" \
    --subscription "$EXPECTED_SUBSCRIPTION_ID" \
    --output table 2>/dev/null || {
      fail "Could not list resources. Check your permissions."
      ERRORS=$((ERRORS + 1))
    }
else
  info "Skipping resource list — fix errors above first."
fi

header "6. Listing SQL databases in elastic pool"
if [ "$ERRORS" -eq 0 ]; then
  echo ""
  az sql elastic-pool list-dbs \
    --resource-group "$EXPECTED_RESOURCE_GROUP" \
    --server "$SQL_SERVER" \
    --name "$SQL_POOL" \
    --subscription "$EXPECTED_SUBSCRIPTION_ID" \
    --output table 2>/dev/null || {
      fail "Could not list SQL databases. Check SQL_SERVER='${SQL_SERVER}' and SQL_POOL='${SQL_POOL}'."
      ERRORS=$((ERRORS + 1))
    }
else
  info "Skipping SQL check — fix errors above first."
fi

header "7. Listing Cosmos DB databases"
if [ "$ERRORS" -eq 0 ]; then
  echo ""
  az cosmosdb sql database list \
    --account-name "$COSMOS_ACCOUNT" \
    --resource-group "$EXPECTED_RESOURCE_GROUP" \
    --subscription "$EXPECTED_SUBSCRIPTION_ID" \
    --output table 2>/dev/null || {
      fail "Could not list Cosmos databases. Check COSMOS_ACCOUNT='${COSMOS_ACCOUNT}'."
      ERRORS=$((ERRORS + 1))
    }
else
  info "Skipping Cosmos check — fix errors above first."
fi

# ---- Final result -----------------------------------------------
echo ""
echo "========================================"
if [ "$ERRORS" -eq 0 ]; then
  echo -e "${GREEN}${BOLD}  Environment verified and ready.${RESET}"
  echo -e "${GREEN}  All checks passed. Happy building!${RESET}"
else
  echo -e "${RED}${BOLD}  Setup verification FAILED — ${ERRORS} error(s) found.${RESET}"
  echo -e "${RED}  Resolve the errors above before proceeding.${RESET}"
  echo ""
  echo "  Common fixes:"
  echo "    - Not logged in       : az login --use-device-code"
  echo "    - Wrong subscription  : az account set --subscription <ID>"
  echo "    - Env vars not set    : check devcontainer.json remoteEnv or export vars manually"
  exit 1
fi
echo "========================================"
