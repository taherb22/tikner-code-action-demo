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
- **invoices_storage** (storage_account): Private storage account for invoices, no public access, TLS 1.2 minimum, accessible via private endpoint.

**Constraints**
- No public access
- TLS 1.2 minimum
- Tags env=dev and owner=platform on every resource

## Files

### `terraform/stinvoicesdemo-storage/modules/network/main.tf`

Creates the virtual network, private-endpoint subnet, blob private DNS zone, and DNS-zone VNet link that the storage module needs.
- azurerm_virtual_network: uses var.address_space (contract), var.region, var.resource_group_name as required by the schema; name is scoped to the environment to avoid collisions.
- azurerm_subnet: private_endpoint_network_policies set to 'Disabled' so the private endpoint NIC can be placed here; no tags attribute — azurerm_subnet schema does not support tags.
- azurerm_private_dns_zone: name 'privatelink.blob.core.windows.net' is the well-known Azure private DNS zone name for Blob storage private endpoints.
- azurerm_private_dns_zone_virtual_network_link: resource_group_name is NOT an argument in azurerm 5.7.0 (the schema only requires name, private_dns_zone_id, virtual_network_id) — removing it fixes the 'Unsupported argument' error from the previous version.
- registration_enabled = false: auto-registration of VM records is not needed; only DNS resolution for the storage private endpoint is required.
- local.tags applies env=var.environment and owner=platform on every resource that accepts tags, satisfying the constraint 'Tags env=dev and owner=platform on every resource'.
- No hardcoded secrets or public access; all resources are internal to the VNet.
- Follows: [azurerm_private_dns_zone_virtual_network_link (azurerm 5.7.0)](https://registry.terraform.io/providers/hashicorp/azurerm/5.7.0/docs/resources/private_dns_zone_virtual_network_link), [azurerm_private_dns_zone (azurerm 5.7.0)](https://registry.terraform.io/providers/hashicorp/azurerm/5.7.0/docs/resources/private_dns_zone), [azurerm_subnet (azurerm 5.7.0)](https://registry.terraform.io/providers/hashicorp/azurerm/5.7.0/docs/resources/subnet), [azurerm_virtual_network (azurerm 5.7.0)](https://registry.terraform.io/providers/hashicorp/azurerm/5.7.0/docs/resources/virtual_network)

### `terraform/stinvoicesdemo-storage/modules/network/outputs.tf`

Exposes the subnet id, private DNS zone id, and VNet id that the storage module requires to create its private endpoint.
- pe_subnet_id: required by the storage module to attach the private endpoint NIC to the correct subnet.
- private_dns_zone_id: required by the storage module's private DNS zone group so DNS resolves the storage account to its private IP.
- vnet_id: required by the storage module (or root) to create the DNS zone VNet link; exposed with the exact name specified in the contract.
- None of these values are sensitive (they are resource IDs), so sensitive = true is not needed.

### `terraform/stinvoicesdemo-storage/modules/network/variables.tf`

Inputs of the 'network' module.
- `region`: value shared by every module (the plan's contract), the same everywhere.
- `environment`: value shared by every module (the plan's contract), the same everywhere.
- `address_space`: value shared by every module (the plan's contract), the same everywhere.
- `pe_subnet_prefix`: value shared by every module (the plan's contract), the same everywhere.
- `resource_group_name`: value shared by every module (the plan's contract), the same everywhere.
- Follows: [Terraform: input variables](https://developer.hashicorp.com/terraform/language/values/variables)

### `terraform/stinvoicesdemo-storage/modules/network/versions.tf`

Fixes the Terraform version and the provider versions the module runs with.
- Pinned to the versions the files were written and checked against (hashicorp/azurerm 5.7.0, hashicorp/random 3.9.1, hashicorp/tls 4.4.1): another version can rename or remove arguments.
- Follows: [Terraform: provider requirements](https://developer.hashicorp.com/terraform/language/providers/requirements)

### `terraform/stinvoicesdemo-storage/modules/storage/main.tf`

Creates the private storage account for invoices, disables all public access, enforces TLS 1.2, and attaches it to the VNet via a private endpoint with DNS zone group integration.
- storage_account_name is a contract key (stinvoicesdemo) used exactly as written – no suffix added per 'Names the user chose' rule.
- resource_group_name and region are system-declared variables consumed as var.resource_group_name and var.region.
- account_tier = Standard and account_replication_type = LRS match the plan config sku = Standard_LRS.
- public_network_access = Disabled (not the deprecated public_network_access_enabled) implements the 'No public access' constraint; the deprecated attribute is explicitly avoided per the resource schema deprecation note.
- min_tls_version = TLS1_2 implements the 'TLS 1.2 minimum' constraint; it is also the only allowed value in provider 5.x.
- https_traffic_only_enabled = true enforces HTTPS-only transport as a security best practice.
- allow_nested_items_to_be_public = false prevents anonymous blob access; default is false but set explicitly for clarity and auditability.
- network_rules default_action = Deny locks the data-plane to the private endpoint only; bypass = [AzureServices] is the minimal set needed for platform services (logging, diagnostics) to continue working.
- pe_subnet_id is a SUBNET id (not a VNet id) passed to subnet_id on the private endpoint, as required by the networking rule.
- subresource_names = [blob] targets the Blob sub-resource of the storage account, which matches the blob private DNS zone supplied by the network module.
- private_dns_zone_group wires the private endpoint to var.private_dns_zone_id so DNS resolves the storage FQDN to the private IP.
- Tags env=dev and owner=platform are applied to every resource via local.common_tags, satisfying the 'Tags env=dev and owner=platform on every resource' constraint.
- vnet_id is received by the module (system-declared) but the DNS zone virtual-network link is created by the network module; this module only consumes the already-linked zone id, so no duplicate link is created here.
- Follows: [azurerm_storage_account (azurerm 5.7.0)](https://registry.terraform.io/providers/hashicorp/azurerm/5.7.0/docs/resources/storage_account), [azurerm_private_endpoint (azurerm 5.7.0)](https://registry.terraform.io/providers/hashicorp/azurerm/5.7.0/docs/resources/private_endpoint)

### `terraform/stinvoicesdemo-storage/modules/storage/outputs.tf`

Exposes the storage account id, its primary blob endpoint, and the primary access key (sensitive) so other modules can reference them.
- storage_account_id exposes the resource id so dependent modules (e.g. backup, CMK) can reference the account.
- storage_account_name echoes the resolved name for downstream modules that need it as a string.
- primary_blob_endpoint exposes the blob URL needed by any application writing to or reading from the account.
- primary_access_key is marked sensitive = true because the schema lists it as a sensitive attribute; this prevents it appearing in plan or state output in plain text.
- private_endpoint_id lets other modules or the root module verify / reference the PE without re-querying Azure.
- No output block for vnet_id or pe_subnet_id: those come from the network module and pass through var.*, not from resources declared here.
- Follows: [azurerm_storage_account (hashicorp/azurerm 5.7.0)](https://registry.terraform.io/providers/hashicorp/azurerm/5.7.0/docs/resources/storage_account), [azurerm_private_endpoint (hashicorp/azurerm 5.7.0)](https://registry.terraform.io/providers/hashicorp/azurerm/5.7.0/docs/resources/private_endpoint)

### `terraform/stinvoicesdemo-storage/modules/storage/variables.tf`

Inputs of the 'storage' module.
- `region`: value shared by every module (the plan's contract), the same everywhere.
- `environment`: value shared by every module (the plan's contract), the same everywhere.
- `storage_account_name`: value shared by every module (the plan's contract), the same everywhere.
- `resource_group_name`: value shared by every module (the plan's contract), the same everywhere.
- `pe_subnet_id`: received from the 'network' module: Subnet id to attach the private endpoint for the storage account.
- `private_dns_zone_id`: received from the 'network' module: Private DNS zone id for blob storage, used in the private endpoint DNS zone group.
- `vnet_id`: received from the 'network' module: VNet id needed to link the private DNS zone to the virtual network.
- Follows: [Terraform: input variables](https://developer.hashicorp.com/terraform/language/values/variables)

### `terraform/stinvoicesdemo-storage/modules/storage/versions.tf`

Fixes the Terraform version and the provider versions the module runs with.
- Pinned to the versions the files were written and checked against (hashicorp/azurerm 5.7.0, hashicorp/random 3.9.1, hashicorp/tls 4.4.1): another version can rename or remove arguments.
- Follows: [Terraform: provider requirements](https://developer.hashicorp.com/terraform/language/providers/requirements)

### `terraform/stinvoicesdemo-storage/main.tf`

Entry point of the Terraform: configures the cloud providers and calls every module, passing each one the shared values and the outputs of the modules it depends on.
- `module.network` (./terraform/modules/network): Creates the virtual network and a dedicated subnet for the private endpoint of the invoices storage account, including the private DNS zone for blob storage.
- `module.storage` (./terraform/modules/storage): Creates the private storage account for invoices with no public access, TLS 1.2 minimum, and a private endpoint connected to the network subnet with DNS zone group integration.
- `module.storage` receives `pe_subnet_id` from `module.network`: Subnet id to attach the private endpoint for the storage account.
- `module.storage` receives `private_dns_zone_id` from `module.network`: Private DNS zone id for blob storage, used in the private endpoint DNS zone group.
- `module.storage` receives `vnet_id` from `module.network`: VNet id needed to link the private DNS zone to the virtual network.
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

- Deploying into the existing resource group rg-tikner-demo (defined in terraform/main.tf, location westeurope).
- Storage account SKU: Standard_LRS (standard default).
- A virtual network (10.0.0.0/16) and private endpoint are added so the storage account is reachable only privately — no public access.
- Region westeurope from the repository's TIKNER.md convention and terraform/main.tf.
