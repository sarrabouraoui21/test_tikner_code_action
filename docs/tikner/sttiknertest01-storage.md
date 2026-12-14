# sttiknertest01-storage

_Written by Tikner with the files of this deployment._

**Objective**: Deploy a private Azure storage account with blob versioning in a new resource group for testing.

**Environment**: dev · **Region**: francecentral

## Architecture

```mermaid
flowchart LR
    resource_group["resource_group<br/>resource_group"]
    network["network<br/>virtual_network"]
    sttiknertest01["sttiknertest01<br/>blob_storage"]
    private_endpoint["private_endpoint<br/>private_endpoint"]
    network --> resource_group
    sttiknertest01 --> resource_group
    sttiknertest01 --> network
    private_endpoint --> sttiknertest01
    private_endpoint --> network
```

- **resource_group** (resource_group): New resource group to hold all resources for this deployment.
- **network** (virtual_network): Virtual network required to provide private access to the storage account.
- **sttiknertest01** (blob_storage): Private Azure storage account with blob versioning enabled.
- **private_endpoint** (private_endpoint): Private endpoint to expose the storage account privately within the virtual network.

**Constraints**
- Storage account must be private (not publicly accessible)
- Blob versioning must be enabled

## Files

### `terraform/foundation.tf`

Creates the Azure resource group that holds all resources for this deployment.
- Uses var.resource_group for the name, which is declared by the system and resolves to 'rg-tikner-test' — the exact name the user chose, so no random suffix is added.
- Uses var.location for the location, which is declared by the system and resolves to 'francecentral' as specified in the deployment plan.
- No tags block is added beyond the required attributes because none were specified in the plan; the schema marks tags as optional.
- No terraform{}, provider, or variable/output blocks are placed in main.tf, following the module file-layout rules.
- Follows: [azurerm_resource_group (azurerm 5.7.0)](https://registry.terraform.io/providers/hashicorp/azurerm/5.7.0/docs/resources/resource_group)

### `terraform/network.tf`

Creates the virtual network and the private-endpoint subnet that the storage module will attach to.
- azurerm_virtual_network uses var.location and var.resource_group_name as required by the system contract; no extra declaration of those variables is needed.
- address_space is provided as a set(string) containing the single value var.vnet_address_space (10.0.0.0/16) as the schema requires.
- Subnets are managed as separate azurerm_subnet resources instead of inline blocks, because the documentation warns that mixing inline subnets with standalone azurerm_subnet resources causes conflicts and overwrites.
- cidrsubnet(var.vnet_address_space, 8, 0) carves a /24 (10.0.0.0/24) from the given /16, giving the private endpoint subnet a correctly sized, non-overlapping CIDR within the VNet address space.
- private_endpoint_network_policies = "Disabled" is the documented requirement for subnets that host private endpoints; it ensures the private endpoint NIC is reachable without policy interference.
- No delegation is applied to the subnet because private endpoints do not require subnet delegation.
- Tags include environment=dev (matching the deployment plan) and managed_by=terraform for operational clarity.
- No inline subnet blocks are used in azurerm_virtual_network to avoid the documented conflict with separate azurerm_subnet resources.
- Follows: [azurerm_virtual_network (azurerm 5.7.0)](https://registry.terraform.io/providers/hashicorp/azurerm/5.7.0/docs/resources/virtual_network), [azurerm_subnet (azurerm 5.7.0)](https://registry.terraform.io/providers/hashicorp/azurerm/5.7.0/docs/resources/subnet)

### `terraform/outputs.tf`

Shows the values the deployment exposes once it is done (sensitive ones stay hidden).
- `foundation_<output>`: what foundation.tf exposes.
- `network_<output>`: what network.tf exposes.
- `storage_<output>`: what storage.tf exposes.
- Follows: [Terraform: output values](https://developer.hashicorp.com/terraform/language/values/outputs)

### `terraform/providers.tf`

Configures the cloud providers the files deploy with.
- No credential is in the files: the providers get them from the environment (the pipeline) at plan and apply time.
- Follows: [Terraform: provider configuration](https://developer.hashicorp.com/terraform/language/providers/configuration)

### `terraform/storage.tf`

Creates the storage account with blob versioning, a private DNS zone linked to the virtual network, and a private endpoint that exposes the storage account exclusively within the VNet.
- public_network_access = "Disabled" implements the constraint 'Storage account must be private'; the previously-used public_network_access_enabled is deprecated in azurerm 5.x and must not be used.
- blob_properties { versioning_enabled = true } implements the constraint 'Blob versioning must be enabled'.
- https_traffic_only_enabled = true enforces TLS-only traffic as a security best practice.
- allow_nested_items_to_be_public = false prevents anonymous blob/container access as a security best practice.
- network_rules { default_action = "Deny" } denies all inbound traffic by default; the private endpoint is the sole ingress path.
- azurerm_private_dns_zone uses resource_group_name from var.resource_group_name so the zone lands in the same resource group as all other resources.
- azurerm_private_dns_zone_virtual_network_link in azurerm 5.7.0 requires private_dns_zone_id (the zone's full resource ID) and virtual_network_id; the old attributes resource_group_name and private_dns_zone_name are NOT valid arguments on this resource in this provider version — this is the fix for the three validation errors.
- The vnet_id local derives the VNet resource ID from the subnet ID by stripping the last two path segments (/subnets/<name>), which is the only information available without an extra data source.
- azurerm_private_endpoint.blob uses subnet_id from var.private_endpoint_subnet_id (a subnet ID, not a VNet ID) as required by the resource schema.
- private_dns_zone_group wires the endpoint to the DNS zone so queries resolve to the private IP inside the VNet.
- depends_on = [azurerm_private_dns_zone_virtual_network_link.blob] ensures the DNS link is in place before the endpoint is created.
- storage_account_name is used exactly as the user chose ('sttiknertest01') with no suffix, per 'Names the user chose'.
- Follows: [azurerm_private_dns_zone_virtual_network_link (azurerm 5.7.0)](https://registry.terraform.io/providers/hashicorp/azurerm/5.7.0/docs/resources/private_dns_zone_virtual_network_link), [azurerm_private_dns_zone (azurerm 5.7.0)](https://registry.terraform.io/providers/hashicorp/azurerm/5.7.0/docs/resources/private_dns_zone), [azurerm_private_endpoint (azurerm 5.7.0)](https://registry.terraform.io/providers/hashicorp/azurerm/5.7.0/docs/resources/private_endpoint), [azurerm_storage_account (azurerm 5.7.0)](https://registry.terraform.io/providers/hashicorp/azurerm/5.7.0/docs/resources/storage_account)

### `terraform/variables.tf`

The values every file shares (names, region, environment...), the plan's values as defaults.
- Change a value here, or with -var / TF_VAR_<name>, and every file follows.
- A secret has no default: it is given at plan time.
- Follows: [Terraform: input variables](https://developer.hashicorp.com/terraform/language/values/variables)

### `terraform/versions.tf`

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
- The Terraform state is kept in the cloud's storage (`backend "azurerm"`, key `dev`), named by repository variables.
- Cloud access uses short-lived GitHub OIDC tokens: no cloud secret is stored in GitHub.
- Follows: [GitHub Actions: workflow syntax](https://docs.github.com/en/actions/writing-workflows/workflow-syntax-for-github-actions), [GitHub Actions: deployment environments and required reviewers](https://docs.github.com/en/actions/deployment/targeting-different-environments/using-environments-for-deployment), [GitHub Actions: OpenID Connect](https://docs.github.com/en/actions/deployment/security-hardening-your-deployments/about-security-hardening-with-openid-connect), [Terraform: azurerm backend](https://developer.hashicorp.com/terraform/language/backend/azurerm), [GitHub OIDC: connect to Azure](https://docs.github.com/en/actions/deployment/security-hardening-your-deployments/configuring-openid-connect-in-azure)

### `PIPELINE.md`

Describes the workflow's jobs and lists the repository variables and the environment to create in GitHub before the first run.
- Follows: [GitHub Actions: variables](https://docs.github.com/en/actions/learn-github-actions/variables), [GitHub Actions: deployment environments and required reviewers](https://docs.github.com/en/actions/deployment/targeting-different-environments/using-environments-for-deployment)

## Validation

Passed: `terraform validate`, checkov and Tikner's rules found nothing blocking.

## Assumptions

- Storage account SKU: Standard tier, LRS replication (cheapest common default)
- TLS 1.2 minimum enforced on the storage account
- A virtual network (10.0.0.0/16) and a private endpoint (blob subresource) are created to satisfy the private access requirement
- Network address space set to 10.0.0.0/16 with a default subnet 10.0.1.0/24
