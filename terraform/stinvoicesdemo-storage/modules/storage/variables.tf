variable "region" {
  description = "Contract value 'region'."
  type        = string
}

variable "environment" {
  description = "Contract value 'environment'."
  type        = string
}

variable "storage_account_name" {
  description = "Contract value 'storage_account_name'."
  type        = string
}

variable "resource_group_name" {
  description = "Contract value 'resource_group_name'."
  type        = string
}

variable "pe_subnet_id" {
  description = "Subnet id to attach the private endpoint for the storage account"
  type        = any
}

variable "private_dns_zone_id" {
  description = "Private DNS zone id for blob storage, used in the private endpoint DNS zone group"
  type        = any
}

variable "vnet_id" {
  description = "VNet id needed to link the private DNS zone to the virtual network"
  type        = any
}
