// Anansi — everything only this app uses. Resource-group scope (rg-anansi-prod).
// Deploy with scripts/deployAzure.ps1, or as a module of the root deployment
// (../deployment/main.bicep).

@description('Region for the Static Web App and the CI identity.')
param location string = 'eastus2'

@description('Shared Azure DNS zone and the resource group it lives in.')
param dnsZoneName string = 'leisurelabs.org'
param dnsZoneResourceGroup string = 'rg-shared-prod'

@description('Subdomain of the zone this app is served from.')
param subdomain string = 'anansi'

// This repo predates the format with immutable IDs that newer repos use. To check it:
//   gh api repos/ActuallyAJL/Anansi/actions/oidc/customization/sub
@description('OIDC subject prefix of the GitHub repo whose main branch may deploy code.')
param githubSubject string = 'repo:ActuallyAJL/Anansi'

resource site 'Microsoft.Web/staticSites@2024-04-01' = {
  name: 'stapp-anansi-prod'
  location: location
  sku: {
    name: 'Free'
    tier: 'Free'
  }
  properties: {}
}

// CNAME in the shared zone (another resource group), hence a module.
module dns 'modules/dns.bicep' = {
  name: 'anansi-dns-prod'
  scope: resourceGroup(dnsZoneResourceGroup)
  params: {
    zoneName: dnsZoneName
    recordName: subdomain
    target: site.properties.defaultHostname
  }
}

resource domain 'Microsoft.Web/staticSites/customDomains@2024-04-01' = {
  parent: site
  name: '${subdomain}.${dnsZoneName}'
  properties: {
    validationMethod: 'cname-delegation'
  }
  dependsOn: [dns]
}

// CI identity: GitHub Actions on main signs in as this with OIDC (no stored credentials)
// and may deploy to the Static Web App only.
resource ciIdentity 'Microsoft.ManagedIdentity/userAssignedIdentities@2023-01-31' = {
  name: 'id-anansi-github-prod'
  location: location
}

resource ciFederation 'Microsoft.ManagedIdentity/userAssignedIdentities/federatedIdentityCredentials@2023-01-31' = {
  parent: ciIdentity
  name: 'github-main'
  properties: {
    issuer: 'https://token.actions.githubusercontent.com'
    subject: '${githubSubject}:ref:refs/heads/main'
    audiences: ['api://AzureADTokenExchange']
  }
}

var contributorRoleId = subscriptionResourceId('Microsoft.Authorization/roleDefinitions', 'b24988ac-6180-42a0-ab88-20f7382dd24c')

resource ciCanDeploySite 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(site.id, ciIdentity.id, contributorRoleId)
  scope: site
  properties: {
    roleDefinitionId: contributorRoleId
    principalId: ciIdentity.properties.principalId
    principalType: 'ServicePrincipal' // Avoids a failure while a new identity replicates.
  }
}

output url string = 'https://${subdomain}.${dnsZoneName}'
output ciClientId string = ciIdentity.properties.clientId
