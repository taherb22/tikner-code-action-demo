# stinvoicesdemo-storage

_Written by Tikner with the files of this deployment._

**Objective**: Private Azure storage account for invoices in the existing resource group rg-tikner-demo.

**Environment**: dev · **Region**: westeurope

## Architecture

```mermaid
flowchart LR
    invoices_network["invoices_network<br/>virtual_network"]
    invoices_storage["invoices_storage<br/>storage_account"]
    invoices_storage --> invoices_network
```

- **invoices_network** (virtual_network): Virtual network to host the private endpoint for the invoices storage account.
- **invoices_storage** (storage_account): Private storage account for invoices, no public access, TLS 1.2 minimum.

**Constraints**
- No public access
- TLS 1.2 minimum

## Files

### `terraform/stinvoicesdemo-storage/modules/network/main.tf`

Creates the virtual network and the private-endpoint subnet that the storage module will use.
- Uses data.azurerm_resource_group to read the existing resource group rather than creating one, so location is derived correctly and no extra resource is managed by this module.
- Virtual network name is prefixed with 'vnet-invoices-' and suffixed with the environment to follow Azure naming conventions while staying unique within the resource group.
- address_space is passed as a set(string) as the schema requires, wrapping var.vnet_address_space in a list literal.
- Subnet is named 'snet-pe-invoices-' + environment for clarity and consistent naming convention.
- private_endpoint_network_policies is set to 'Disabled' on the subnet: Azure requires this for private endpoints to function correctly (NSG/UDR policies are bypassed for private endpoint NICs).
- Tags carry environment and owner from the contract variables, meeting the plan's tag_env / tag_owner requirements.
- No variable or output blocks are present in main.tf, as required by the module rules.
- Follows: [azurerm_subnet (azurerm 5.7.0)](https://registry.terraform.io/providers/hashicorp/azurerm/5.7.0/docs/resources/subnet), [azurerm_virtual_network (azurerm 5.7.0)](https://registry.terraform.io/providers/hashicorp/azurerm/5.7.0/docs/resources/virtual_network), [data.azurerm_resource_group (azurerm 5.7.0)](https://registry.terraform.io/providers/hashicorp/azurerm/5.7.0/docs/data-sources/resource_group)

### `terraform/stinvoicesdemo-storage/modules/network/outputs.tf`

Exposes the private-endpoint subnet ID so the storage module can attach its private endpoint to it.
- Output name 'private_endpoint_subnet_id' matches exactly what the contract requires so the root module can wire it straight to the storage module.
- The subnet id is not a sensitive value, so sensitive = true is not set.
- Only output blocks are present in this file, as required by the module rules.

### `terraform/stinvoicesdemo-storage/modules/network/variables.tf`

Inputs of the 'network' module.
- `region`: value shared by every module (the plan's contract), the same everywhere.
- `vnet_address_space`: value shared by every module (the plan's contract), the same everywhere.
- `subnet_address_prefix`: value shared by every module (the plan's contract), the same everywhere.
- `environment`: value shared by every module (the plan's contract), the same everywhere.
- `owner`: value shared by every module (the plan's contract), the same everywhere.
- `resource_group_name`: value shared by every module (the plan's contract), the same everywhere.
- Follows: [Terraform: input variables](https://developer.hashicorp.com/terraform/language/values/variables)

### `terraform/stinvoicesdemo-storage/modules/network/versions.tf`

Fixes the Terraform version and the provider versions the module runs with.
- Pinned to the versions the files were written and checked against (hashicorp/azurerm 5.7.0, hashicorp/random 3.9.1, hashicorp/tls 4.4.1): another version can rename or remove arguments.
- Follows: [Terraform: provider requirements](https://developer.hashicorp.com/terraform/language/providers/requirements)

### `terraform/stinvoicesdemo-storage/modules/storage/main.tf`

Creates the invoices storage account with no public access and TLS 1.2, plus a private DNS zone, DNS VNet link, and private endpoint so the account is reachable only from within the virtual network.
- The root cause of the previous failure was that azurerm_private_dns_zone_virtual_network_link does not accept a resource_group_name argument – it is derived from the private_dns_zone_id. The argument has been removed.
- storage_account_name is set to var.storage_account_name ('stinvoicesdemo') exactly as the user chose; no random suffix is added per the 'Names the user chose' rule.
- public_network_access = 'Disabled' implements the 'No public access' constraint using the current non-deprecated attribute (public_network_access_enabled is deprecated in azurerm 5.x).
- min_tls_version = 'TLS1_2' and https_traffic_only_enabled = true implement the 'TLS 1.2 minimum' constraint.
- network_rules default_action = 'Deny' with bypass = ['AzureServices'] ensures all traffic is blocked at the firewall level; the private endpoint is the only data path.
- allow_nested_items_to_be_public = false prevents anonymous public blob access (security hardening).
- cross_tenant_replication_enabled = false reduces data-exfiltration risk.
- azurerm_private_dns_zone 'privatelink.blob.core.windows.net' is the standard Azure private-link DNS zone for blob storage.
- azurerm_private_dns_zone_virtual_network_link links the DNS zone to the VNet so that clients in the VNet resolve the storage account name to the private IP.
- The VNet and subnet names/resource-group are derived from var.private_endpoint_subnet_id by splitting the ARM resource ID, avoiding the need for extra variables.
- azurerm_private_endpoint uses subnet_id = var.private_endpoint_subnet_id (a subnet ID, not a VNet ID) as required by the resource schema.
- private_dns_zone_group registers the private endpoint NIC IP in the DNS zone automatically, completing end-to-end private name resolution.
- depends_on = [azurerm_private_dns_zone_virtual_network_link.blob] ensures the DNS zone is linked to the VNet before the endpoint's DNS registration fires.
- All resources use var.resource_group_name so they land in the existing resource group rg-tikner-demo.
- Tags env and owner are applied to every resource for governance.
- Follows: [azurerm_private_dns_zone_virtual_network_link (azurerm 5.7.0)](https://registry.terraform.io/providers/hashicorp/azurerm/5.7.0/docs/resources/private_dns_zone_virtual_network_link), [azurerm_private_dns_zone (azurerm 5.7.0)](https://registry.terraform.io/providers/hashicorp/azurerm/5.7.0/docs/resources/private_dns_zone), [azurerm_private_endpoint (azurerm 5.7.0)](https://registry.terraform.io/providers/hashicorp/azurerm/5.7.0/docs/resources/private_endpoint), [azurerm_storage_account (azurerm 5.7.0)](https://registry.terraform.io/providers/hashicorp/azurerm/5.7.0/docs/resources/storage_account), [data.azurerm_resource_group (azurerm 5.7.0)](https://registry.terraform.io/providers/hashicorp/azurerm/5.7.0/docs/data-sources/resource_group), [data.azurerm_subnet (azurerm 5.7.0)](https://registry.terraform.io/providers/hashicorp/azurerm/5.7.0/docs/data-sources/subnet), [data.azurerm_virtual_network (azurerm 5.7.0)](https://registry.terraform.io/providers/hashicorp/azurerm/5.7.0/docs/data-sources/virtual_network)

### `terraform/stinvoicesdemo-storage/modules/storage/outputs.tf`

Exposes the storage account identifiers, endpoints, sensitive connection credentials, and private endpoint/DNS details for consumption by other modules.
- primary_access_key, primary_connection_string, and primary_blob_connection_string are marked sensitive = true because the azurerm_storage_account schema lists them as sensitive attributes.
- All other outputs are non-sensitive identifiers and endpoints that other modules may need to integrate with the storage account.
- private_endpoint_id and private_dns_zone_id/name are exposed so the network or other modules can reference or verify the private networking setup.

### `terraform/stinvoicesdemo-storage/modules/storage/variables.tf`

Inputs of the 'storage' module.
- `region`: value shared by every module (the plan's contract), the same everywhere.
- `storage_account_name`: value shared by every module (the plan's contract), the same everywhere.
- `environment`: value shared by every module (the plan's contract), the same everywhere.
- `owner`: value shared by every module (the plan's contract), the same everywhere.
- `resource_group_name`: value shared by every module (the plan's contract), the same everywhere.
- `private_endpoint_subnet_id`: received from the 'network' module: Subnet id in which to place the private endpoint for the storage account.
- Follows: [Terraform: input variables](https://developer.hashicorp.com/terraform/language/values/variables)

### `terraform/stinvoicesdemo-storage/modules/storage/versions.tf`

Fixes the Terraform version and the provider versions the module runs with.
- Pinned to the versions the files were written and checked against (hashicorp/azurerm 5.7.0, hashicorp/random 3.9.1, hashicorp/tls 4.4.1): another version can rename or remove arguments.
- Follows: [Terraform: provider requirements](https://developer.hashicorp.com/terraform/language/providers/requirements)

### `terraform/stinvoicesdemo-storage/main.tf`

Entry point of the Terraform: configures the cloud providers and calls every module, passing each one the shared values and the outputs of the modules it depends on.
- `module.network` (./terraform/modules/network): Creates the virtual network and a subnet for the private endpoint of the invoices storage account.
- `module.storage` (./terraform/modules/storage): Creates the private storage account for invoices with no public access and TLS 1.2 minimum, plus a private endpoint and DNS zone.
- `module.storage` receives `private_endpoint_subnet_id` from `module.network`: Subnet id in which to place the private endpoint for the storage account.
- The shared values of the plan's contract are passed literally, so every module uses the same names and settings.
- No credential is in the files: the providers get them from the environment (the pipeline) at plan and apply time.
- Follows: [Terraform: module blocks](https://developer.hashicorp.com/terraform/language/modules/syntax), [Terraform: provider configuration](https://developer.hashicorp.com/terraform/language/providers/configuration), [hashicorp/azurerm 5.7.0](https://registry.terraform.io/providers/hashicorp/azurerm/5.7.0/docs)

### `terraform/stinvoicesdemo-storage/outputs.tf`

Shows the values every module exposes once the deployment is done (sensitive ones stay hidden).
- `network_<output>`: the outputs of the 'network' module.
- `storage_<output>`: the outputs of the 'storage' module.
- Follows: [Terraform: output values](https://developer.hashicorp.com/terraform/language/values/outputs)

### `terraform/stinvoicesdemo-storage/versions.tf`

Fixes the Terraform version and the provider versions the module runs with.
- Pinned to the versions the files were written and checked against (hashicorp/azurerm 5.7.0, hashicorp/random 3.9.1, hashicorp/tls 4.4.1): another version can rename or remove arguments.
- `backend "azurerm"`: the Terraform state is kept in the cloud storage the GitHub workflow names (PIPELINE.md), one state per environment; the workflow configures it.
- Follows: [Terraform: provider requirements](https://developer.hashicorp.com/terraform/language/providers/requirements), [Terraform: azurerm backend](https://developer.hashicorp.com/terraform/language/backend/azurerm)

### `.github/workflows/tikner-deploy.yml`

GitHub Actions workflow that checks and deploys the Terraform in terraform/ to the dev environment from the `develop` branch.
- `terraform_validate`: `fmt -check`, `init -backend=false`, `validate`; every run, pull requests included, automatic, at once.
- `terraform_plan_dev`: plans the changes; the plan is saved as a workflow artifact (`tfplan`, readable `tfplan.txt`); on a push to `develop`, automatic, after `terraform_validate`.
- `terraform_apply_dev`: applies exactly the plan saved by `terraform_plan_dev`; on a push to `develop`, after a reviewer of the environment approves it, after `terraform_plan_dev`.
- `terraform_destroy_dev`: destroys everything the Terraform deployed; when the workflow is run by hand with `destroy`, after a reviewer of the environment approves it, at once.
- Apply waits for a reviewer of the GitHub environment `dev`: nothing changes in the cloud until someone approves it.
- The plan job's saved plan is the one applied, so what was reviewed is exactly what is deployed.
- One run at a time per environment (concurrency): two runs never change the same Terraform state together.
- The Terraform state is kept in the cloud's storage (`backend "azurerm"`, key `stinvoicesdemo-storage-dev`), named by repository variables.
- Cloud access uses short-lived GitHub OIDC tokens: no cloud secret is stored in GitHub.
- Follows: [GitHub Actions: workflow syntax](https://docs.github.com/en/actions/writing-workflows/workflow-syntax-for-github-actions), [GitHub Actions: deployment environments and required reviewers](https://docs.github.com/en/actions/deployment/targeting-different-environments/using-environments-for-deployment), [GitHub Actions: OpenID Connect](https://docs.github.com/en/actions/deployment/security-hardening-your-deployments/about-security-hardening-with-openid-connect), [Terraform: azurerm backend](https://developer.hashicorp.com/terraform/language/backend/azurerm), [GitHub OIDC: connect to Azure](https://docs.github.com/en/actions/deployment/security-hardening-your-deployments/configuring-openid-connect-in-azure)

### `PIPELINE.md`

Describes the workflow's jobs and lists the repository variables and the environment to create in GitHub before the first run.
- Follows: [GitHub Actions: variables](https://docs.github.com/en/actions/learn-github-actions/variables), [GitHub Actions: deployment environments and required reviewers](https://docs.github.com/en/actions/deployment/targeting-different-environments/using-environments-for-deployment)

## Validation

Passed: `terraform validate`, checkov and Tikner's rules found nothing blocking.

## Assumptions

- Region westeurope taken from TIKNER.md and confirmed in terraform/main.tf (azurerm_resource_group.demo location).
- Existing resource group rg-tikner-demo taken from terraform/main.tf (azurerm_resource_group.demo).
- Tags env=dev and owner=platform taken from the request (matching TIKNER.md and terraform/main.tf conventions).
- Storage account SKU: Standard LRS (safe default for cost).
- A virtual network (10.0.0.0/16) and a subnet (10.0.1.0/24) are added to host the private endpoint for the storage account — required for private access.
