output "storage_account_id" {
  description = "Resource ID of the invoices storage account."
  value       = azurerm_storage_account.invoices.id
}

output "storage_account_name" {
  description = "Name of the invoices storage account."
  value       = azurerm_storage_account.invoices.name
}

output "primary_blob_endpoint" {
  description = "Primary blob endpoint of the invoices storage account (private)."
  value       = azurerm_storage_account.invoices.primary_blob_endpoint
}

output "primary_access_key" {
  description = "Primary access key for the invoices storage account."
  value       = azurerm_storage_account.invoices.primary_access_key
  sensitive   = true
}

output "primary_connection_string" {
  description = "Primary connection string for the invoices storage account."
  value       = azurerm_storage_account.invoices.primary_connection_string
  sensitive   = true
}

output "primary_blob_connection_string" {
  description = "Primary blob connection string for the invoices storage account."
  value       = azurerm_storage_account.invoices.primary_blob_connection_string
  sensitive   = true
}

output "private_endpoint_id" {
  description = "Resource ID of the blob private endpoint."
  value       = azurerm_private_endpoint.blob.id
}

output "private_dns_zone_id" {
  description = "Resource ID of the blob private DNS zone."
  value       = azurerm_private_dns_zone.blob.id
}

output "private_dns_zone_name" {
  description = "Name of the blob private DNS zone (privatelink.blob.core.windows.net)."
  value       = azurerm_private_dns_zone.blob.name
}
