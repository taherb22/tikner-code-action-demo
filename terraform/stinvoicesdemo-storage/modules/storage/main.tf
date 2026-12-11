# ---------------------------------------------------------------------------
# Data sources – read the existing resource group and derive the VNet that
# owns the private-endpoint subnet (needed for the DNS zone VNet link).
# The subnet ID is parsed via Terraform's built-in split/element functions;
# the data source itself only needs name, vnet name and resource group name
# as its three required arguments (no "id" attribute exists on this data source).
# ---------------------------------------------------------------------------
data "azurerm_resource_group" "this" {
  name = var.resource_group_name
}

locals {
  # Azure subnet resource IDs follow the pattern:
  # /subscriptions/{sub}/resourceGroups/{rg}/providers/Microsoft.Network/virtualNetworks/{vnet}/subnets/{subnet}
  # Index positions (0-based after splitting on "/"):
  #   0  = ""
  #   1  = "subscriptions"
  #   2  = {subscriptionId}
  #   3  = "resourceGroups"
  #   4  = {resourceGroupName}
  #   5  = "providers"
  #   6  = "Microsoft.Network"
  #   7  = "virtualNetworks"
  #   8  = {virtualNetworkName}
  #   9  = "subnets"
  #   10 = {subnetName}
  subnet_id_parts       = split("/", var.private_endpoint_subnet_id)
  subnet_name           = local.subnet_id_parts[10]
  vnet_name             = local.subnet_id_parts[8]
  subnet_resource_group = local.subnet_id_parts[4]
}

data "azurerm_subnet" "private_endpoint" {
  name                 = local.subnet_name
  virtual_network_name = local.vnet_name
  resource_group_name  = local.subnet_resource_group
}

data "azurerm_virtual_network" "this" {
  name                = local.vnet_name
  resource_group_name = local.subnet_resource_group
}

# ---------------------------------------------------------------------------
# Storage account
# ---------------------------------------------------------------------------
resource "azurerm_storage_account" "invoices" {
  name                     = var.storage_account_name # "stinvoicesdemo" – user-chosen name, no suffix
  resource_group_name      = var.resource_group_name
  location                 = var.region
  account_tier             = "Standard"
  account_replication_type = "LRS"

  # Constraint: TLS 1.2 minimum
  min_tls_version            = "TLS1_2"
  https_traffic_only_enabled = true

  # Constraint: No public access
  # Use non-deprecated attribute (public_network_access replaces public_network_access_enabled)
  public_network_access = "Disabled"

  # Deny all network traffic at the firewall level; the private endpoint
  # is the sole allowed path.
  network_rules {
    default_action = "Deny"
    bypass         = ["AzureServices"]
  }

  # Security hardening: prevent public blob access and cross-tenant replication
  allow_nested_items_to_be_public  = false
  cross_tenant_replication_enabled = false

  tags = {
    env   = var.environment
    owner = var.owner
  }
}

# ---------------------------------------------------------------------------
# Private DNS zone for blob storage
# Standard Azure private-link DNS zone name for blob:
# privatelink.blob.core.windows.net
# ---------------------------------------------------------------------------
resource "azurerm_private_dns_zone" "blob" {
  name                = "privatelink.blob.core.windows.net"
  resource_group_name = var.resource_group_name

  tags = {
    env   = var.environment
    owner = var.owner
  }
}

# ---------------------------------------------------------------------------
# Link the private DNS zone to the virtual network so that VMs/services in
# the VNet resolve the storage account's private IP via this zone.
# Note: azurerm_private_dns_zone_virtual_network_link does NOT accept a
# resource_group_name argument – the resource group is derived from the
# private_dns_zone_id automatically.
# ---------------------------------------------------------------------------
resource "azurerm_private_dns_zone_virtual_network_link" "blob" {
  name                = "link-${var.storage_account_name}-blob"
  private_dns_zone_id = azurerm_private_dns_zone.blob.id
  virtual_network_id  = data.azurerm_virtual_network.this.id

  tags = {
    env   = var.environment
    owner = var.owner
  }
}

# ---------------------------------------------------------------------------
# Private endpoint – attaches the storage account to the subnet and
# registers the NIC's private IP in the DNS zone above.
# ---------------------------------------------------------------------------
resource "azurerm_private_endpoint" "blob" {
  name                = "pe-${var.storage_account_name}-blob"
  resource_group_name = var.resource_group_name
  location            = var.region
  subnet_id           = var.private_endpoint_subnet_id # subnet id, not VNet id

  private_service_connection {
    name                           = "psc-${var.storage_account_name}-blob"
    private_connection_resource_id = azurerm_storage_account.invoices.id
    subresource_names              = ["blob"]
    is_manual_connection           = false
  }

  private_dns_zone_group {
    name                 = "dns-group-blob"
    private_dns_zone_ids = [azurerm_private_dns_zone.blob.id]
  }

  tags = {
    env   = var.environment
    owner = var.owner
  }

  depends_on = [azurerm_private_dns_zone_virtual_network_link.blob]
}
