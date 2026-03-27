// ============================================================
// main.bicep — Starter Bicep template
// Ring-fenced to a single resource group.
// Always run what-if before deploying:
//   az deployment group what-if \
//     --resource-group <RG> \
//     --template-file infra/main.bicep
// ============================================================

// ------------------------------------------------------------
// Parameters
// ------------------------------------------------------------

@description('Azure region for all resources. Defaults to the resource group location.')
param location string = resourceGroup().location

@description('Name of the resource group (informational — deployment is already scoped to it).')
param resourceGroupName string = resourceGroup().name

@description('Short project name used to name resources. Lowercase letters and hyphens only.')
@minLength(2)
@maxLength(20)
param projectName string

@description('Deployment environment.')
@allowed([
  'dev'
  'staging'
  'prod'
])
param environment string = 'dev'

// ------------------------------------------------------------
// Variables
// ------------------------------------------------------------

var nameSuffix = '${projectName}-${environment}'
var tags = {
  project: projectName
  environment: environment
  managedBy: 'bicep'
}

// ============================================================
// EXISTING RESOURCES — reference without re-creating
// ============================================================

// ------------------------------------------------------------
// Reference the existing SQL server (read-only — never recreate)
// ------------------------------------------------------------
/*
resource sqlServer 'Microsoft.Sql/servers@2022-05-01-preview' existing = {
  name: '[FILL IN — SQL server name without .database.windows.net, e.g. myco-sql-dev]'
}
*/

// ------------------------------------------------------------
// Reference the existing SQL elastic pool (read-only — never recreate)
// ------------------------------------------------------------
/*
resource elasticPool 'Microsoft.Sql/servers/elasticPools@2022-05-01-preview' existing = {
  parent: sqlServer
  name: '[FILL IN — elastic pool name, e.g. myco-dev-pool]'
}
*/

// ------------------------------------------------------------
// Reference the existing Cosmos DB account (read-only — never recreate)
// ------------------------------------------------------------
/*
resource cosmosAccount 'Microsoft.DocumentDB/databaseAccounts@2023-04-15' existing = {
  name: '[FILL IN — Cosmos account name, e.g. myco-cosmos-dev]'
}
*/

// ============================================================
// NEW RESOURCES — create inside existing servers/accounts
// ============================================================

// ------------------------------------------------------------
// Add a new SQL database to the existing elastic pool
// Uncomment and fill in the sqlServer + elasticPool references above first.
// ------------------------------------------------------------
/*
resource sqlDatabase 'Microsoft.Sql/servers/databases@2022-05-01-preview' = {
  parent: sqlServer
  name: '${nameSuffix}-db'
  location: location
  tags: tags
  sku: {
    name: 'ElasticPool'
    tier: 'GeneralPurpose'
  }
  properties: {
    elasticPoolId: elasticPool.id
    collation: 'SQL_Latin1_General_CP1_CI_AS'
  }
}
*/

// ------------------------------------------------------------
// Add a new Cosmos DB SQL database to the existing account
// Uncomment and fill in the cosmosAccount reference above first.
// ------------------------------------------------------------
/*
resource cosmosDatabase 'Microsoft.DocumentDB/databaseAccounts/sqlDatabases@2023-04-15' = {
  parent: cosmosAccount
  name: '${nameSuffix}-db'
  tags: tags
  properties: {
    resource: {
      id: '${nameSuffix}-db'
    }
    options: {
      // Serverless accounts do not support throughput settings — omit this block for serverless.
      // Uncomment below only for provisioned throughput accounts:
      // throughput: 400
    }
  }
}
*/

// ------------------------------------------------------------
// Add a Cosmos container (uncomment cosmosDatabase above first)
// ------------------------------------------------------------
/*
resource cosmosContainer 'Microsoft.DocumentDB/databaseAccounts/sqlDatabases/containers@2023-04-15' = {
  parent: cosmosDatabase
  name: '[FILL IN — container name, e.g. users, events, orders]'
  tags: tags
  properties: {
    resource: {
      id: '[FILL IN — same as container name]'
      partitionKey: {
        paths: [
          '/[FILL IN — partition key field, e.g. userId, tenantId]'
        ]
        kind: 'Hash'
      }
      indexingPolicy: {
        indexingMode: 'consistent'
        automatic: true
      }
    }
  }
}
*/

// ============================================================
// KEY VAULT — store connection strings as secrets
// Never hardcode credentials anywhere.
// ============================================================

// Reference an existing Key Vault in the same RG
/*
resource keyVault 'Microsoft.KeyVault/vaults@2023-02-01' existing = {
  name: '[FILL IN — Key Vault name in your RG]'
}
*/

// Store a SQL connection string as a Key Vault secret
/*
resource sqlConnStringSecret 'Microsoft.KeyVault/vaults/secrets@2023-02-01' = {
  parent: keyVault
  name: 'sql-connectionstring-${projectName}'
  properties: {
    value: 'Server=tcp:[SQL_SERVER].database.windows.net,1433;Initial Catalog=${nameSuffix}-db;Authentication=Active Directory Default;'
    attributes: {
      enabled: true
    }
  }
}
*/

// Store a Cosmos connection string as a Key Vault secret
/*
resource cosmosConnStringSecret 'Microsoft.KeyVault/vaults/secrets@2023-02-01' = {
  parent: keyVault
  name: 'cosmos-connectionstring-${projectName}'
  properties: {
    // Retrieve the primary connection string from the existing Cosmos account:
    value: cosmosAccount.listConnectionStrings().connectionStrings[0].connectionString
    attributes: {
      enabled: true
    }
  }
}
*/

// ============================================================
// Outputs
// ============================================================

output resourceGroupName string = resourceGroupName
output location string = location
output projectName string = projectName
output nameSuffix string = nameSuffix
