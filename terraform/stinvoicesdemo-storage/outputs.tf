output "network_pe_subnet_id" {
  value = module.network.pe_subnet_id
}

output "network_private_dns_zone_id" {
  value = module.network.private_dns_zone_id
}

output "network_vnet_id" {
  value = module.network.vnet_id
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

output "storage_private_endpoint_id" {
  value = module.storage.private_endpoint_id
}
