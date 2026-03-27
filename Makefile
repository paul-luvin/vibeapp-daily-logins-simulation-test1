# Azure Cloud Dev Environment — Makefile
# All commands are scoped to the ring-fenced subscription and resource group.

SUBSCRIPTION_ID := [YOUR SUBSCRIPTION ID]
RESOURCE_GROUP  := [YOUR RG NAME]
LOCATION        := [YOUR REGION]
SQL_SERVER      := [YOUR SQL SERVER NAME]
SQL_POOL        := [YOUR POOL NAME]
COSMOS_ACCOUNT  := [YOUR COSMOS ACCOUNT NAME]

.PHONY: help login whoami verify list list-sql list-cosmos new-sql new-cosmos whatif deploy keyvault-list

help: ## Show all available targets
	@echo "Azure Cloud Dev Environment — Available Commands"
	@echo "================================================="
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | \
		awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36mmake %-16s\033[0m %s\n", $$1, $$2}'

login: ## Log in to Azure and set the subscription
	az login --use-device-code
	az account set --subscription $(SUBSCRIPTION_ID)
	@echo ""
	@echo "Subscription set to $(SUBSCRIPTION_ID)"

whoami: ## Show current Azure account and confirm the RG exists
	@echo "=== Current Azure Account ==="
	az account show --output table
	@echo ""
	@echo "=== Resource Group Check ==="
	az group show \
		--name $(RESOURCE_GROUP) \
		--subscription $(SUBSCRIPTION_ID) \
		--output table

verify: ## Verify subscription and RG match expected values
	@echo "Verifying Azure environment..."
	@CURRENT_SUB=$$(az account show --query id -o tsv 2>/dev/null); \
	if [ "$$CURRENT_SUB" != "$(SUBSCRIPTION_ID)" ]; then \
		echo "\033[31mERROR: Current subscription $$CURRENT_SUB does not match expected $(SUBSCRIPTION_ID)\033[0m"; \
		exit 1; \
	fi; \
	echo "Subscription OK: $(SUBSCRIPTION_ID)"
	@RG_EXISTS=$$(az group exists --name $(RESOURCE_GROUP) --subscription $(SUBSCRIPTION_ID)); \
	if [ "$$RG_EXISTS" != "true" ]; then \
		echo "\033[31mERROR: Resource group $(RESOURCE_GROUP) does not exist in subscription $(SUBSCRIPTION_ID)\033[0m"; \
		exit 1; \
	fi; \
	echo "Resource group OK: $(RESOURCE_GROUP)"
	@echo "\033[32mEnvironment verified successfully.\033[0m"

list: ## List all resources in the resource group
	az resource list \
		--resource-group $(RESOURCE_GROUP) \
		--subscription $(SUBSCRIPTION_ID) \
		--output table

list-sql: ## List all databases in the SQL elastic pool
	az sql elastic-pool list-dbs \
		--resource-group $(RESOURCE_GROUP) \
		--server $(SQL_SERVER) \
		--name $(SQL_POOL) \
		--subscription $(SUBSCRIPTION_ID) \
		--output table

list-cosmos: ## List all databases in the Cosmos DB account
	az cosmosdb sql database list \
		--account-name $(COSMOS_ACCOUNT) \
		--resource-group $(RESOURCE_GROUP) \
		--subscription $(SUBSCRIPTION_ID) \
		--output table

new-sql: ## Create a new SQL database in the elastic pool (prompts for project name)
	@read -p "Project name: " name; \
	echo "Creating SQL database $${name}-db in pool $(SQL_POOL)..."; \
	az sql db create \
		--resource-group $(RESOURCE_GROUP) \
		--server $(SQL_SERVER) \
		--elastic-pool $(SQL_POOL) \
		--name $${name}-db \
		--subscription $(SUBSCRIPTION_ID); \
	echo ""; \
	echo "Verifying..."; \
	az sql elastic-pool list-dbs \
		--resource-group $(RESOURCE_GROUP) \
		--server $(SQL_SERVER) \
		--name $(SQL_POOL) \
		--subscription $(SUBSCRIPTION_ID) \
		--output table

new-cosmos: ## Create a new Cosmos DB database (prompts for project name)
	@read -p "Project name: " name; \
	echo "Creating Cosmos database $${name}-db in account $(COSMOS_ACCOUNT)..."; \
	az cosmosdb sql database create \
		--account-name $(COSMOS_ACCOUNT) \
		--resource-group $(RESOURCE_GROUP) \
		--name $${name}-db \
		--subscription $(SUBSCRIPTION_ID); \
	echo ""; \
	echo "Verifying..."; \
	az cosmosdb sql database list \
		--account-name $(COSMOS_ACCOUNT) \
		--resource-group $(RESOURCE_GROUP) \
		--subscription $(SUBSCRIPTION_ID) \
		--output table

whatif: ## Run Bicep what-if deployment (prompts for template filename)
	@read -p "Bicep template filename (in infra/): " tmpl; \
	echo "Running what-if for infra/$${tmpl}..."; \
	az deployment group what-if \
		--resource-group $(RESOURCE_GROUP) \
		--template-file infra/$${tmpl} \
		--subscription $(SUBSCRIPTION_ID)

deploy: ## Deploy a Bicep template to the RG (prompts for template filename)
	@read -p "Bicep template filename (in infra/): " tmpl; \
	echo "Deploying infra/$${tmpl} to $(RESOURCE_GROUP)..."; \
	az deployment group create \
		--resource-group $(RESOURCE_GROUP) \
		--template-file infra/$${tmpl} \
		--subscription $(SUBSCRIPTION_ID); \
	echo ""; \
	echo "Post-deploy resource list:"; \
	az resource list \
		--resource-group $(RESOURCE_GROUP) \
		--subscription $(SUBSCRIPTION_ID) \
		--output table

keyvault-list: ## List all secret names in the Key Vault
	@KV_NAME=$$(az keyvault list \
		--resource-group $(RESOURCE_GROUP) \
		--subscription $(SUBSCRIPTION_ID) \
		--query "[0].name" -o tsv); \
	if [ -z "$$KV_NAME" ]; then \
		echo "\033[31mERROR: No Key Vault found in $(RESOURCE_GROUP)\033[0m"; \
		exit 1; \
	fi; \
	echo "Key Vault: $$KV_NAME"; \
	az keyvault secret list \
		--vault-name $$KV_NAME \
		--subscription $(SUBSCRIPTION_ID) \
		--query "[].name" \
		--output table
