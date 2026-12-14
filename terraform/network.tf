# Creates the virtual network and subnets needed for private access to the storage account, including a dedicated subnet for the private endpoint.

locals {
  vnet_name                    = "vnet-tikner-test"
  private_endpoint_subnet_name = "snet-tikner-pe"

  # Carve a /24 out of the supplied /16 for the private endpoint subnet
  private_endpoint_subnet_cidr = cidrsubnet(var.vnet_address_space, 8, 0)
}

resource "azurerm_virtual_network" "this" {
  name                = local.vnet_name
  location            = var.location
  resource_group_name = azurerm_resource_group.this.name
  address_space       = [var.vnet_address_space]

  tags = {
    environment = "dev"
    managed_by  = "terraform"
  }
}

resource "azurerm_subnet" "private_endpoint" {
  name                 = local.private_endpoint_subnet_name
  resource_group_name  = azurerm_resource_group.this.name
  virtual_network_name = azurerm_virtual_network.this.name
  address_prefixes     = [local.private_endpoint_subnet_cidr]

  # Required to be Disabled (default) so that private endpoints in this
  # subnet are not affected by Network Security Group / Route Table policies,
  # which allows the private endpoint NIC to be reachable.
  private_endpoint_network_policies = "Disabled"
}
