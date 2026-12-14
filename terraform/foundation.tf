# Creates the resource group that holds all resources for this deployment.

resource "azurerm_resource_group" "this" {
  name     = var.resource_group
  location = var.location
}
