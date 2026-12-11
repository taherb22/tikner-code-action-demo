variable "region" {
  description = "Contract value 'region'."
  type        = string
}

variable "storage_account_name" {
  description = "Contract value 'storage_account_name'."
  type        = string
}

variable "environment" {
  description = "Contract value 'environment'."
  type        = string
}

variable "owner" {
  description = "Contract value 'owner'."
  type        = string
}

variable "resource_group_name" {
  description = "Contract value 'resource_group_name'."
  type        = string
}

variable "private_endpoint_subnet_id" {
  description = "Subnet id in which to place the private endpoint for the storage account"
  type        = any
}
