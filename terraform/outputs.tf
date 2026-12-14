output "foundation_resource_group_name" {
  value = azurerm_resource_group.this.name
}

output "network_private_endpoint_subnet_id" {
  value = azurerm_subnet.private_endpoint.id
}

output "storage_storage_account_id" {
  value = azurerm_storage_account.this.id
}

output "storage_storage_account_name" {
  value = azurerm_storage_account.this.name
}

output "storage_primary_blob_endpoint" {
  value = azurerm_storage_account.this.primary_blob_endpoint
}

output "storage_primary_access_key" {
  value     = azurerm_storage_account.this.primary_access_key
  sensitive = true
}

output "storage_primary_connection_string" {
  value     = azurerm_storage_account.this.primary_connection_string
  sensitive = true
}

output "storage_primary_blob_connection_string" {
  value     = azurerm_storage_account.this.primary_blob_connection_string
  sensitive = true
}

output "storage_private_endpoint_id" {
  value = azurerm_private_endpoint.blob.id
}

output "storage_private_dns_zone_id" {
  value = azurerm_private_dns_zone.blob.id
}
