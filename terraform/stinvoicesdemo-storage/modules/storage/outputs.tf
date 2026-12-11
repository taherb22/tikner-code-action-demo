output "storage_account_id" {
  description = "Resource id of the invoices storage account."
  value       = azurerm_storage_account.invoices.id
}

output "storage_account_name" {
  description = "Name of the invoices storage account."
  value       = azurerm_storage_account.invoices.name
}

output "primary_blob_endpoint" {
  description = "Primary blob service endpoint URL of the invoices storage account."
  value       = azurerm_storage_account.invoices.primary_blob_endpoint
}

output "primary_access_key" {
  description = "Primary access key of the invoices storage account (sensitive)."
  value       = azurerm_storage_account.invoices.primary_access_key
  sensitive   = true
}

output "private_endpoint_id" {
  description = "Resource id of the blob private endpoint."
  value       = azurerm_private_endpoint.invoices_blob.id
}
