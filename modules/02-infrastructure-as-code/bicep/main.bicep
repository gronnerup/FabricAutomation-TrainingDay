// The Azure part of the platform for one environment: a resource group (new or existing)
// and a Fabric capacity. Deployed at subscription scope, because that is where resource
// groups live.
//
// Bicep stops at the Azure Resource Manager boundary. Workspaces, domains and tenant
// settings live behind the Fabric REST API, so this route ends at the capacity. Follow up
// with Terraform's workspaces root, or the Fabric CLI.

targetScope = 'subscription'

@description('Short name that keeps your resources apart, for example your initials.')
param prefix string

@allowed(['dev', 'test', 'prod'])
param environment string

param location string = 'northeurope'

@description('true creates the resource group, false deploys into an existing, empty one.')
param createResourceGroup bool = true

@description('Defaults to rg-<prefix>-<environment>.')
param resourceGroupName string = 'rg-${prefix}-${environment}'

@description('Defaults to fc<prefix without hyphens><environment>, the name Terraform looks for.')
param capacityName string = 'fc${replace(prefix, '-', '')}${environment}'

@allowed(['F2', 'F4', 'F8', 'F16', 'F32', 'F64'])
param capacitySku string = 'F2'

@description('UPNs for users, object IDs for service principals. Include the pipeline identity.')
@minLength(1)
param capacityAdmins array

var tags = {
  workload: 'fabric-automation-training-day'
  environment: environment
}

resource newResourceGroup 'Microsoft.Resources/resourceGroups@2024-03-01' = if (createResourceGroup) {
  name: resourceGroupName
  location: location
  tags: tags
}

module capacity 'capacity.bicep' = {
  name: 'fabric-capacity-${environment}'
  scope: resourceGroup(resourceGroupName)
  params: {
    name: capacityName
    location: location
    sku: capacitySku
    admins: capacityAdmins
    tags: tags
  }
  dependsOn: [newResourceGroup]
}

output resourceGroupName string = resourceGroupName
output capacityName string = capacity.outputs.name
