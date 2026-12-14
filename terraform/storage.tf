# Creates the private Azure storage account with blob versioning enabled and a private endpoint exposing it within the virtual network.

###############################################################################
# locals
###############################################################################
locals {
  # Derive the VNet id from the subnet id: everything up to (but not including)
  # the "/subnets/..." segment.
  vnet_id = join("/", slice(
    split("/", azurerm_subnet.private_endpoint.id),
    0,
    length(split("/", azurerm_subnet.private_endpoint.id)) - 2
  ))
}

###############################################################################
# Storage Account
###############################################################################
resource "azurerm_storage_account" "this" {
  name                     = var.storage_account_name
  resource_group_name      = azurerm_resource_group.this.name
  location                 = var.location
  account_tier             = var.account_tier
  account_replication_type = var.account_replication_type
  min_tls_version          = var.min_tls_version

  # Constraint: Storage account must be private (not publicly accessible).
  # Using the non-deprecated attribute public_network_access instead of
  # public_network_access_enabled (deprecated in azurerm 5.x).
  public_network_access = "Disabled"

  # Security best-practice: enforce HTTPS-only traffic.
  https_traffic_only_enabled = true

  # Security best-practice: disallow anonymous public access to blobs/containers.
  allow_nested_items_to_be_public = false

  # Constraint: Blob versioning must be enabled.
  blob_properties {
    versioning_enabled = true
  }

  # Security best-practice: deny all network traffic by default; the private
  # endpoint (below) is the only ingress path.
  network_rules {
    default_action = "Deny"
    bypass         = ["AzureServices"]
  }

  tags = {
    environment = "dev"
    managed_by  = "terraform"
  }
}

###############################################################################
# Private DNS Zone for blob storage
###############################################################################
resource "azurerm_private_dns_zone" "blob" {
  name                = "privatelink.blob.core.windows.net"
  resource_group_name = azurerm_resource_group.this.name
}

# Link the DNS zone to the virtual network so name resolution works inside the
# VNet. azurerm_private_dns_zone_virtual_network_link in azurerm 5.x takes
# private_dns_zone_id (not resource_group_name + private_dns_zone_name).
resource "azurerm_private_dns_zone_virtual_network_link" "blob" {
  name                 = "link-blob-dns"
  private_dns_zone_id  = azurerm_private_dns_zone.blob.id
  virtual_network_id   = local.vnet_id
  registration_enabled = false
}

###############################################################################
# Private Endpoint
###############################################################################
resource "azurerm_private_endpoint" "blob" {
  name                = "pe-${var.storage_account_name}-blob"
  resource_group_name = azurerm_resource_group.this.name
  location            = var.location
  # subnet_id receives a SUBNET id (not a VNet id) from the network module.
  subnet_id = azurerm_subnet.private_endpoint.id

  private_service_connection {
    name                           = "psc-${var.storage_account_name}-blob"
    private_connection_resource_id = azurerm_storage_account.this.id
    subresource_names              = ["blob"]
    is_manual_connection           = false
  }

  private_dns_zone_group {
    name                 = "dns-zone-group-blob"
    private_dns_zone_ids = [azurerm_private_dns_zone.blob.id]
  }

  tags = {
    environment = "dev"
    managed_by  = "terraform"
  }

  depends_on = [azurerm_private_dns_zone_virtual_network_link.blob]
}
