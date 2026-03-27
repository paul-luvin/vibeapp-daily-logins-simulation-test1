# ============================================================
# Azure Dev Environment — Makefile
# All commands are scoped to the ring-fenced subscription & RG.
# ============================================================

# ---- Configuration (fill these in) -------------------------
SUBSCRIPTION_ID   := [FILL IN — e.g. xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx]
RESOURCE_GROUP    := [FILL IN — e.g. myco-rg-dev]
LOCATION          := [FILL IN — e.g. australiaeast]
SQL_SERVER        := [FILL IN — without .database.windows.net, e.g. myco-sql-dev]
SQL_POOL          := [FILL IN — e.g. myco-dev-pool]
COSMOS_ACCOUNT    := [FILL IN — e.g. myco-cosmos-dev]
# ------------------------------------------------------------

.PHONY: help login whoami verify list list-sql list-cosmos \
        new-sql new-cosmos whatif deploy keyvault-list

# Default target
.DEFAULT_GOAL := help

## help — List all available make targets with descriptions
help:
	@echo ""
	@echo "Azure Dev Environment — Available Commands"
	@echo "==========================================="
	@grep -E '^## ' $(MAKEFILE_LIST) | sed 's/^## /  make /' | sort
	@echo ""

## login — Log in to Azure with device code and set the correct subscription
login:
	@echo ">>> Logging in to Azure..."
	az login --use-device-code
	@echo ">>> Setting subscription to $(SUBSCRIPTION_ID)..."
	az account set --subscription $(SUBSCRIPTION_ID)
	@echo ">>> Done. Current account:"
	az account show --output table

## whoami — Show current Azure account and confirm the resource group exists
whoami:
	@echo ">>> Current Azure account:"
	az account show --output table
	@echo ""
	@echo ">>> Confirming resource group exists..."
	az group show \
	  --name $(RESOURCE_GROUP) \
	  --subscription $(SUBSCRIPTION_ID) \
	  --output table

## verify — Confirm subscription ID and RG match expected values; error loudly if wrong
verify:
	@echo ">>> Verifying Azure environment..."
	@CURRENT_SUB=$$(az account show --query id --output tsv 2>/dev/null); \
	if [ "$$CURRENT_SUB" != "$(SUBSCRIPTION_ID)" ]; then \
	  echo ""; \
	  echo "ERROR: Subscription mismatch!"; \
	  echo "  Expected : $(SUBSCRIPTION_ID)"; \
	  echo "  Current  : $$CURRENT_SUB"; \
	  echo ""; \
	  echo "Run 'make login' to set the correct subscription."; \
	  exit 1; \
	fi
	@RG_STATE=$$(az group show \
	  --name $(RESOURCE_GROUP) \
	  --subscription $(SUBSCRIPTION_ID) \
	  --query properties.provisioningState \
	  --output tsv 2>/dev/null); \
	if [ "$$RG_STATE" != "Succeeded" ]; then \
	  echo ""; \
	  echo "ERROR: Resource group '$(RESOURCE_GROUP)' not found or not in Succeeded state."; \
	  echo "  State: $$RG_STATE"; \
	  exit 1; \
	fi
	@echo ""
	@echo "  Subscription : $(SUBSCRIPTION_ID) [OK]"
	@echo "  Resource Group: $(RESOURCE_GROUP) [OK]"
	@echo ""
	@echo "Environment verified."

## list — List all resources in the resource group
list:
	@echo ">>> Resources in $(RESOURCE_GROUP):"
	az resource list \
	  --resource-group $(RESOURCE_GROUP) \
	  --subscription $(SUBSCRIPTION_ID) \
	  --output table

## list-sql — List all databases in the SQL elastic pool
list-sql:
	@echo ">>> Databases in elastic pool $(SQL_POOL) on server $(SQL_SERVER):"
	az sql elastic-pool list-dbs \
	  --resource-group $(RESOURCE_GROUP) \
	  --server $(SQL_SERVER) \
	  --name $(SQL_POOL) \
	  --subscription $(SUBSCRIPTION_ID) \
	  --output table

## list-cosmos — List all databases in the Cosmos DB account
list-cosmos:
	@echo ">>> Databases in Cosmos account $(COSMOS_ACCOUNT):"
	az cosmosdb sql database list \
	  --account-name $(COSMOS_ACCOUNT) \
	  --resource-group $(RESOURCE_GROUP) \
	  --subscription $(SUBSCRIPTION_ID) \
	  --output table

## new-sql — Create a new SQL database inside the elastic pool (prompts for project name)
new-sql:
	@read -p "Project name (DB will be named <project>-db): " name; \
	if [ -z "$$name" ]; then echo "ERROR: Project name cannot be empty."; exit 1; fi; \
	DB_NAME="$$name-db"; \
	echo ""; \
	echo ">>> Creating database '$$DB_NAME' in pool '$(SQL_POOL)' on server '$(SQL_SERVER)'..."; \
	az sql db create \
	  --resource-group $(RESOURCE_GROUP) \
	  --server $(SQL_SERVER) \
	  --elastic-pool $(SQL_POOL) \
	  --name $$DB_NAME \
	  --subscription $(SUBSCRIPTION_ID); \
	echo ""; \
	echo ">>> Verifying — current databases in pool:"; \
	az sql elastic-pool list-dbs \
	  --resource-group $(RESOURCE_GROUP) \
	  --server $(SQL_SERVER) \
	  --name $(SQL_POOL) \
	  --subscription $(SUBSCRIPTION_ID) \
	  --output table

## new-cosmos — Create a new Cosmos DB database inside the existing account (prompts for project name)
new-cosmos:
	@read -p "Project name (DB will be named <project>-db): " name; \
	if [ -z "$$name" ]; then echo "ERROR: Project name cannot be empty."; exit 1; fi; \
	DB_NAME="$$name-db"; \
	echo ""; \
	echo ">>> Creating Cosmos database '$$DB_NAME' in account '$(COSMOS_ACCOUNT)'..."; \
	az cosmosdb sql database create \
	  --account-name $(COSMOS_ACCOUNT) \
	  --resource-group $(RESOURCE_GROUP) \
	  --name $$DB_NAME \
	  --subscription $(SUBSCRIPTION_ID); \
	echo ""; \
	echo ">>> Verifying — current Cosmos databases:"; \
	az cosmosdb sql database list \
	  --account-name $(COSMOS_ACCOUNT) \
	  --resource-group $(RESOURCE_GROUP) \
	  --subscription $(SUBSCRIPTION_ID) \
	  --output table

## whatif — Run a Bicep what-if deployment (prompts for template filename in /infra/)
whatif:
	@read -p "Bicep template filename (in infra/, e.g. main.bicep): " template; \
	if [ -z "$$template" ]; then echo "ERROR: Template filename cannot be empty."; exit 1; fi; \
	TEMPLATE_PATH="infra/$$template"; \
	if [ ! -f "$$TEMPLATE_PATH" ]; then \
	  echo "ERROR: File '$$TEMPLATE_PATH' not found."; exit 1; \
	fi; \
	echo ""; \
	echo ">>> Running what-if for $$TEMPLATE_PATH..."; \
	echo "    Subscription : $(SUBSCRIPTION_ID)"; \
	echo "    Resource Group: $(RESOURCE_GROUP)"; \
	echo ""; \
	az deployment group what-if \
	  --resource-group $(RESOURCE_GROUP) \
	  --template-file $$TEMPLATE_PATH \
	  --subscription $(SUBSCRIPTION_ID)

## deploy — Deploy a Bicep template to the resource group (prompts for template filename)
deploy:
	@read -p "Bicep template filename (in infra/, e.g. main.bicep): " template; \
	if [ -z "$$template" ]; then echo "ERROR: Template filename cannot be empty."; exit 1; fi; \
	TEMPLATE_PATH="infra/$$template"; \
	if [ ! -f "$$TEMPLATE_PATH" ]; then \
	  echo "ERROR: File '$$TEMPLATE_PATH' not found."; exit 1; \
	fi; \
	echo ""; \
	echo ">>> Deploying $$TEMPLATE_PATH..."; \
	echo "    Subscription : $(SUBSCRIPTION_ID)"; \
	echo "    Resource Group: $(RESOURCE_GROUP)"; \
	echo ""; \
	az deployment group create \
	  --resource-group $(RESOURCE_GROUP) \
	  --template-file $$TEMPLATE_PATH \
	  --subscription $(SUBSCRIPTION_ID) \
	  --output table; \
	echo ""; \
	echo ">>> Post-deploy resource list:"; \
	az resource list \
	  --resource-group $(RESOURCE_GROUP) \
	  --subscription $(SUBSCRIPTION_ID) \
	  --output table

## keyvault-list — List all secret names in the Key Vault (no values shown)
keyvault-list:
	@echo ">>> Finding Key Vault in resource group $(RESOURCE_GROUP)..."; \
	KV_NAME=$$(az keyvault list \
	  --resource-group $(RESOURCE_GROUP) \
	  --subscription $(SUBSCRIPTION_ID) \
	  --query "[0].name" \
	  --output tsv 2>/dev/null); \
	if [ -z "$$KV_NAME" ]; then \
	  echo "ERROR: No Key Vault found in resource group $(RESOURCE_GROUP)."; exit 1; \
	fi; \
	echo ">>> Secrets in Key Vault '$$KV_NAME' (names only):"; \
	az keyvault secret list \
	  --vault-name $$KV_NAME \
	  --query "[].name" \
	  --output table
