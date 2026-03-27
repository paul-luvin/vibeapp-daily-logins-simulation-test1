# Claude Code Session Context — Ring-Fenced Azure Dev Environment

This file is read automatically at the start of every Claude Code session.
All rules below apply to **every action, command, deploy, and suggestion** in this repo.

---

## Environment Constants

```
AZURE_SUBSCRIPTION_ID = [FILL IN — e.g. xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx]
AZURE_RESOURCE_GROUP  = [FILL IN — e.g. myco-rg-dev]
AZURE_LOCATION        = [FILL IN — e.g. australiaeast]

SQL_SERVER_HOSTNAME   = [FILL IN — e.g. myco-sql-dev.database.windows.net]
SQL_SERVER_NAME       = [FILL IN — hostname without .database.windows.net, e.g. myco-sql-dev]
SQL_ELASTIC_POOL      = [FILL IN — e.g. myco-dev-pool]

COSMOS_ACCOUNT_NAME   = [FILL IN — e.g. myco-cosmos-dev]
```

---

## CRITICAL — Ring-Fence Rules (apply to every single action, forever)

1. **Every** `az` CLI command, Bicep deploy, SDK call, and resource reference must include:
   - `--subscription [SUBSCRIPTION ID]`
   - `--resource-group [RG NAME]`
2. Before running any command that creates, modifies, or deletes a resource, confirm it targets only the RG above.
3. If a command would operate outside this subscription or resource group — **stop immediately and warn the user** before doing anything.
4. Never assume a default subscription. Always pass `--subscription` explicitly.
5. If you are unsure whether an action stays within scope, **ask first**.

---

## SQL Elastic Pool Rules

- **Never** provision a new SQL server or a standalone database outside the pool.
- For any project needing a relational database, create a new database **inside the existing elastic pool**.
- Name every database after its project: `projectname-db` (e.g. `invoicing-db`, `api-db`).
- Connection strings **always** go into Key Vault — never hardcoded, never in `.env` files.

### Create a new database in the pool
```bash
az sql db create \
  --resource-group [RG NAME] \
  --server [SQL SERVER NAME] \
  --elastic-pool [POOL NAME] \
  --name [project-name]-db \
  --subscription [SUBSCRIPTION ID]
```

### Verify after creation
```bash
az sql elastic-pool list-dbs \
  --resource-group [RG NAME] \
  --server [SQL SERVER NAME] \
  --name [POOL NAME] \
  --output table
```

---

## Cosmos DB Rules

- **Never** provision a new Cosmos DB account.
- For any project needing a document/NoSQL store, create a new database **inside the existing Cosmos account**.
- Name databases after their project: `projectname-db`.
- Name containers after their entity type (e.g. `users`, `events`, `orders`).
- **Choose the partition key carefully — it cannot be changed after creation.**
- Prefer **serverless throughput** for new dev databases unless instructed otherwise.
- Connection strings and keys go into Key Vault only — never hardcoded.

### Create a new Cosmos database
```bash
az cosmosdb sql database create \
  --account-name [COSMOS ACCOUNT NAME] \
  --resource-group [RG NAME] \
  --name [project-name]-db \
  --subscription [SUBSCRIPTION ID]
```

### Create a container
```bash
az cosmosdb sql container create \
  --account-name [COSMOS ACCOUNT NAME] \
  --resource-group [RG NAME] \
  --database-name [project-name]-db \
  --name [container-name] \
  --partition-key-path /[partitionKey] \
  --subscription [SUBSCRIPTION ID]
```

### Verify after creation
```bash
az cosmosdb sql database list \
  --account-name [COSMOS ACCOUNT NAME] \
  --resource-group [RG NAME] \
  --output table
```

---

## IaC / Bicep Rules

- **Always use Bicep** for infrastructure — never ARM JSON, never Terraform.
- All Bicep templates live in `/infra/`. Never place templates elsewhere.
- **Always run a what-if before any deploy:**
  ```bash
  az deployment group what-if \
    --resource-group [RG NAME] \
    --template-file infra/[template].bicep \
    --subscription [SUBSCRIPTION ID]
  ```
- Review what-if output carefully. Only proceed if the changes are expected.
- Never deploy infrastructure changes without the user reviewing the what-if output.

---

## Git Rules

- **Always commit infra changes before deploying.**
- Push to GitHub Enterprise before running any `az deployment group create`.
- This ensures every deployed state is traceable to a commit.
- Commit message format for infra: `infra: [description of change]`
- Commit message format for app code: `feat/fix/chore: [description]`

---

## Key Vault Rules

- **All secrets, connection strings, API keys, and passwords go to Key Vault.**
- Never hardcode secrets in any file — not in code, not in `.env`, not in Bicep parameters files checked into git.
- Never log secrets to console or terminal output.
- Reference secrets in app code via the Key Vault SDK or managed identity.
- Bicep parameter files with secrets must use Key Vault references, not literal values.

---

## After Every Deploy

Run this command to confirm deployed resources:
```bash
az resource list \
  --resource-group [RG NAME] \
  --subscription [SUBSCRIPTION ID] \
  --output table
```

---

## Permissions — Ask Before Acting

**Never** perform these without explicit user confirmation:

- Creating service principals
- Creating Azure AD / Entra app registrations
- Assigning or modifying RBAC roles
- Modifying network security groups or firewall rules
- Deleting any resource
- Any action outside the ring-fenced subscription/RG

---

## Required Folder Structure

Every project in this repo must follow this structure:

```
/src        → application code (Node.js, Python, etc.)
/infra      → all Bicep templates (main.bicep + modules)
/scripts    → helper and automation shell scripts
/docs       → project documentation
```

Do not place Bicep files in `/src`. Do not place application code in `/infra`.

---

## Quick Reference — Most Common Commands

```bash
# Verify environment
make verify

# List all resources in RG
make list

# List SQL databases
make list-sql

# List Cosmos databases
make list-cosmos

# Create a new SQL database in the pool
make new-sql

# Create a new Cosmos database
make new-cosmos

# Run Bicep what-if
make whatif

# Deploy Bicep template
make deploy

# List Key Vault secrets
make keyvault-list
```
