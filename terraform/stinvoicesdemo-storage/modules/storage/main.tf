# ---------------------------------------------------------------------------
# locals
# ---------------------------------------------------------------------------
locals {
  common_tags = {
    env   = "dev"
    owner = "platform"
  }
}

# ---------------------------------------------------------------------------
# Storage account
# ---------------------------------------------------------------------------
resource "azurerm_storage_account" "invoices" {
  name                = var.storage_account_name
  resource_group_name = var.resource_group_name
  location            = var.region

  account_tier             = "Standard"
  account_replication_type = "LRS"

  # Security: reject all traffic that does not come through the private endpoint
  public_network_access = "Disabled"

  # Security: TLS 1.2 is the only accepted version as of provider 5.x
  min_tls_version = "TLS1_2"

  # Security: HTTPS-only transport
  https_traffic_only_enabled = true

  # Security: prevent anonymous blob access inside containers
  allow_nested_items_to_be_public = false

  # Security: deny all network paths by default; the private endpoint is the
  # sole allowed channel (AzureServices bypass kept minimal)
  network_rules {
    default_action = "Deny"
    bypass         = ["AzureServices"]
  }

  tags = local.common_tags
}

# ---------------------------------------------------------------------------
# Private endpoint – attaches the storage account to the PE subnet
# ---------------------------------------------------------------------------
resource "azurerm_private_endpoint" "invoices_blob" {
  name                = "pe-${var.storage_account_name}-blob"
  resource_group_name = var.resource_group_name
  location            = var.region

  # subnet_id must be a SUBNET id, never a VNet id
  subnet_id = var.pe_subnet_id

  private_service_connection {
    name                           = "psc-${var.storage_account_name}-blob"
    private_connection_resource_id = azurerm_storage_account.invoices.id
    subresource_names              = ["blob"]
    is_manual_connection           = false
  }

  # DNS zone group – auto-registers the private IP in the blob DNS zone
  private_dns_zone_group {
    name                 = "blob-dns-zone-group"
    private_dns_zone_ids = [var.private_dns_zone_id]
  }

  tags = local.common_tags
}
