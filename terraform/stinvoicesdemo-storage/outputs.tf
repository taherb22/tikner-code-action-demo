output "network_private_endpoint_subnet_id" {
  value = module.network.private_endpoint_subnet_id
}

output "storage_storage_account_id" {
  value = module.storage.storage_account_id
}

output "storage_storage_account_name" {
  value = module.storage.storage_account_name
}

output "storage_primary_blob_endpoint" {
  value = module.storage.primary_blob_endpoint
}

output "storage_primary_access_key" {
  value     = module.storage.primary_access_key
  sensitive = true
}

output "storage_primary_connection_string" {
  value     = module.storage.primary_connection_string
  sensitive = true
}

output "storage_primary_blob_connection_string" {
  value     = module.storage.primary_blob_connection_string
  sensitive = true
}

output "storage_private_endpoint_id" {
  value = module.storage.private_endpoint_id
}

output "storage_private_dns_zone_id" {
  value = module.storage.private_dns_zone_id
}

output "storage_private_dns_zone_name" {
  value = module.storage.private_dns_zone_name
}
