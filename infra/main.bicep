// ============================================================================
// Main Bicep Template — Ring-Fenced Azure Dev Environment
// ============================================================================
// Always run what-if before deploying:
//   az deployment group what-if \
//     --resource-group $AZURE_RESOURCE_GROUP \
//     --template-file infra/main.bicep \
//     --subscription $AZURE_SUBSCRIPTION_ID
// ============================================================================

// ---------------------------------------------------------------------------
// Parameters
// ---------------------------------------------------------------------------

@description('Azure region for all resources. Defaults to the resource group location.')
param location string = resourceGroup().location

@description('Name of the project. Used for naming child resources.')
param projectName string

@allowed([
  'dev'
  'staging'
  'prod'
])
@description('Deployment environment.')
param environment string = 'dev'

@description('Name of the existing SQL Server (without .database.windows.net).')
param sqlServerName string

@description('Name of the existing SQL elastic pool.')
param sqlPoolName string

@description('Name of the existing Cosmos DB account.')
param cosmosAccountName string

// ---------------------------------------------------------------------------
// Existing Resources — References (never recreate these)
// ---------------------------------------------------------------------------

// Reference the existing SQL Server
resource existingSqlServer 'Microsoft.Sql/servers@2023-08-01-preview' existing = {
  name: sqlServerName
}

// Reference the existing SQL elastic pool
resource existingSqlPool 'Microsoft.Sql/servers/elasticPools@2023-08-01-preview' existing = {
  parent: existingSqlServer
  name: sqlPoolName
}

// Reference the existing Cosmos DB account
resource existingCosmosAccount 'Microsoft.DocumentDB/databaseAccounts@2024-02-15-preview' existing = {
  name: cosmosAccountName
}

// ---------------------------------------------------------------------------
// New SQL Database in the Elastic Pool
// ---------------------------------------------------------------------------
// Uncomment the block below to add a new SQL database to the existing pool.
//
// resource projectSqlDb 'Microsoft.Sql/servers/databases@2023-08-01-preview' = {
//   parent: existingSqlServer
//   name: '${projectName}-db'
//   location: location
//   sku: {
//     name: 'ElasticPool'
//     tier: 'GeneralPurpose'
//     capacity: 0
//   }
//   properties: {
//     elasticPoolId: existingSqlPool.id
//   }
// }

// ---------------------------------------------------------------------------
// New Cosmos DB Database
// ---------------------------------------------------------------------------
// Uncomment the block below to add a new Cosmos SQL database.
//
// resource projectCosmosDb 'Microsoft.DocumentDB/databaseAccounts/sqlDatabases@2024-02-15-preview' = {
//   parent: existingCosmosAccount
//   name: '${projectName}-db'
//   properties: {
//     resource: {
//       id: '${projectName}-db'
//     }
//   }
// }

// ---------------------------------------------------------------------------
// Key Vault — Store Connection Strings as Secrets
// ---------------------------------------------------------------------------
// Uncomment and customise to create a Key Vault and store a connection string.
//
// resource keyVault 'Microsoft.KeyVault/vaults@2023-07-01' = {
//   name: '${projectName}-${environment}-kv'
//   location: location
//   properties: {
//     sku: {
//       family: 'A'
//       name: 'standard'
//     }
//     tenantId: subscription().tenantId
//     enableRbacAuthorization: true
//   }
// }
//
// resource sqlConnectionStringSecret 'Microsoft.KeyVault/vaults/secrets@2023-07-01' = {
//   parent: keyVault
//   name: '${projectName}-sql-connection-string'
//   properties: {
//     value: 'Server=tcp:${existingSqlServer.name}.database.windows.net,1433;Database=${projectName}-db;'
//   }
// }

// ---------------------------------------------------------------------------
// Outputs
// ---------------------------------------------------------------------------

output resourceGroupName string = resourceGroup().name
output location string = location
output projectName string = projectName
output environment string = environment
