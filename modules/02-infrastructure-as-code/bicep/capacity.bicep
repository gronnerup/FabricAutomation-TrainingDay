// A Fabric capacity. The only Fabric resource Azure Resource Manager knows about.

param name string
param location string
param sku string
param admins array
param tags object

resource capacity 'Microsoft.Fabric/capacities@2023-11-01' = {
  name: name
  location: location
  sku: {
    name: sku
    tier: 'Fabric'
  }
  properties: {
    administration: {
      members: admins
    }
  }
  tags: tags
}

output name string = capacity.name
output id string = capacity.id
