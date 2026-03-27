# Claude Code — Ring-Fenced Azure Dev Environment

This file is read by Claude Code at the start of every session.
All rules below are mandatory and apply to every action taken.

---

## Azure Constants (ring-fence scope)

```
AZURE_SUBSCRIPTION_ID = [YOUR SUBSCRIPTION ID]
AZURE_RESOURCE_GROUP  = [YOUR RG NAME]
AZURE_LOCATION        = [YOUR REGION]
```

## Pre-Provisioned Resources

```
AZURE_SQL_SERVER      = [YOUR SQL SERVER NAME]          # e.g. myco-sql-dev (without .database.windows.net)
AZURE_SQL_POOL        = [YOUR POOL NAME]                # e.g. myco-dev-pool
AZURE_COSMOS_ACCOUNT  = [YOUR COSMOS ACCOUNT NAME]      # e.g. myco-cosmos-dev
```

---

## Ring-Fence Rules (CRITICAL — applies to every action)

1. **Every** `az` command, Bicep deploy, SDK call, and config reference MUST target
   only the subscription, resource group, and location listed above.
2. Always include `--subscription $AZURE_SUBSCRIPTION_ID` and
   `--resource-group $AZURE_RESOURCE_GROUP` in every Azure CLI command.
3. If a command would operate outside this scope, **stop and warn the user**
   before doing anything.
4. Never create service principals, AAD app registrations, or RBAC role
   assignments without explicitly asking the user first.

---

## SQL Elastic Pool Rules

- An elastic pool already exists. **Never** create a new SQL server or
  standalone database outside the pool.
- Always create new project databases **inside** the existing pool.
- Naming convention: `<project-name>-db` (e.g. `invoicing-db`).
- Connection strings go into **Key Vault only** — never hardcoded, never in
  `.env` files.
- After creating a DB, verify:
  ```bash
  az sql elastic-pool list-dbs \
    --resource-group $AZURE_RESOURCE_GROUP \
    --server $AZURE_SQL_SERVER \
    --name $AZURE_SQL_POOL \
    --subscription $AZURE_SUBSCRIPTION_ID \
    --output table
  ```

---

## Cosmos DB Rules

- A Cosmos DB account already exists. **Never** create a new Cosmos account.
- Always create new databases **inside** the existing account.
- Name databases after their project, containers after their entity type.
- Choose the partition key carefully — **it cannot be changed after creation**.
- Prefer serverless throughput for dev databases unless told otherwise.
- Connection strings and keys go into **Key Vault only**.
- After creating a DB, verify:
  ```bash
  az cosmosdb sql database list \
    --account-name $AZURE_COSMOS_ACCOUNT \
    --resource-group $AZURE_RESOURCE_GROUP \
    --subscription $AZURE_SUBSCRIPTION_ID \
    --output table
  ```

---

## Infrastructure as Code (IaC) Rules

- Always use **Bicep** for infrastructure definitions.
- Store all Bicep templates in `/infra/`.
- **Always run what-if before any deploy:**
  ```bash
  az deployment group what-if \
    --resource-group $AZURE_RESOURCE_GROUP \
    --template-file infra/<template>.bicep \
    --subscription $AZURE_SUBSCRIPTION_ID
  ```
- Commit infra changes to Git **before** deploying.
- Push to GitHub Enterprise **before** deploying.

---

## Key Vault Rule

All secrets, connection strings, API keys, and credentials go into
**Azure Key Vault only**. Never store them in:
- Source code
- `.env` files
- `local.settings.json`
- Pipeline variables (use Key Vault references instead)

---

## Folder Structure (always follow)

```
/src        → application code
/infra      → all Bicep templates
/scripts    → helper scripts
/docs       → any documentation
```

---

## Git Rules

- Always commit infra changes before deploying.
- Push to GitHub Enterprise before deploying.
- Use descriptive commit messages that reference the Azure resources affected.

---

## Post-Deploy Verification

After every deploy, run:
```bash
az resource list \
  --resource-group $AZURE_RESOURCE_GROUP \
  --subscription $AZURE_SUBSCRIPTION_ID \
  --output table
```

---

## Quick Reference Commands

```bash
# Verify environment
make verify

# List all resources in the RG
make list

# List SQL databases in pool
make list-sql

# List Cosmos databases
make list-cosmos

# Create a new SQL DB in the pool
make new-sql

# Create a new Cosmos DB
make new-cosmos

# Run Bicep what-if
make whatif

# Deploy Bicep template
make deploy
```
