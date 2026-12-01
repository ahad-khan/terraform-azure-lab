# terraform-azure-lab
init plan apply destroy

# Azure Infrastructure as Code with Terraform

**Deploying and managing a secure Linux VM environment in Microsoft Azure using Terraform, built and refactored step by step from the Windows command line.**

| | |
|---|---|
| **Author** | Ahad Khan, IT Service Desk Analyst, working towards Systems / Cloud Engineering |
| **Tools** | Terraform, Azure CLI, PowerShell, Git, VS Code |
| **Cloud** | Microsoft Azure (UK South) |
| **Status** | Active. Modular refactor complete, remote state next |

---

## Overview

This project provisions a small but complete Azure environment entirely as code:

- A resource group
- A virtual network and subnet
- A network security group that allows SSH **only from my own IP address**
- An Ubuntu 24.04 LTS virtual machine with **SSH key authentication only** (passwords disabled)
- A static public IP for remote access

All of it can be created, changed and destroyed with a few Terraform commands, so the lab costs nothing when it isn't in use and can be rebuilt identically at any time.

I built it by hand rather than from a template, first as a single flat configuration and then refactored into reusable modules, so that I understand each resource and how they depend on each other.

---

## Skills demonstrated

| Area | What this project shows |
|---|---|
| **Infrastructure as Code** | Declarative resources, the `init` → `plan` → `apply` → `destroy` lifecycle, idempotent deployments |
| **Terraform structure** | Input variables with types and validation, `locals`, outputs, reusable modules, module-to-module references |
| **State management** | Refactoring live infrastructure with `moved` blocks so that nothing is destroyed or recreated; inspecting state with `terraform state list` |
| **Azure networking** | VNets, subnets, NSGs and rules, NIC and public IP association, availability zones |
| **Security** | Least-privilege inbound access (single-IP SSH rule), key-only SSH, sensitive variables, keeping state and secrets out of Git |
| **Troubleshooting** | Diagnosing Azure capacity, zone and quota errors from Terraform output and the Azure CLI (see below) |
| **Version control** | Incremental commits, `.gitignore` for state/secrets, provider lock file committed |

---

## Architecture

```
Azure Subscription
└── Resource Group: rg-tflab                         (UK South)
    ├── module "network"
    │   ├── Virtual Network: vnet-tflab               10.10.0.0/16
    │   │   └── Subnet: snet-vm                       10.10.1.0/24
    │   └── Network Security Group: nsg-tflab
    │       └── Inbound: allow TCP 22 from <my IP>/32 only
    │
    └── module "vm"
        ├── Public IP: pip-tflab                      Static, Standard SKU
        ├── Network Interface: nic-tflab              → snet-vm
        └── Linux VM: vm-tflab                        Ubuntu 24.04 LTS, B-series
                                                      Availability zone pinned
                                                      SSH key only
```

All resources carry common tags (`environment`, `owner`, `project`, `managed_by = Terraform`) for cost tracking and ownership.

---

## Repository structure

```
terraform-azure-lab/
├── main.tf                  # Root: locals, resource group, module calls
├── variables.tf             # Root input variables (typed, validated)
├── outputs.tf               # SSH command and other outputs
├── providers.tf             # azurerm provider configuration
├── versions.tf              # Terraform and provider version pins
├── .terraform.lock.hcl      # Provider lock file (committed)
├── .gitignore               # Excludes state, tfvars and .terraform/
└── modules/
    ├── network/             # VNet, subnet, NSG, NSG association
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    └── vm/                  # Public IP, NIC, Linux VM
        ├── main.tf
        ├── variables.tf
        └── outputs.tf
```

The root module only wires things together. The network module's `subnet_id` output feeds directly into the VM module, which also tells Terraform to build the network before the VM.

---

## How to deploy

### Prerequisites

- Terraform ≥ 1.6
- Azure CLI
- An Azure subscription
- An SSH key pair (`ssh-keygen -t rsa -b 4096`)

### Steps (PowerShell)

```powershell
# 1. Authenticate
az login
az account show --query id -o tsv          # subscription ID

# 2. Find your public IP for the SSH rule
(Invoke-RestMethod https://api.ipify.org) + "/32"

# 3. Create terraform.tfvars (git-ignored)
#    subscription_id = "<id>"
#    my_ip           = "<ip>/32"

# 4. Deploy
terraform init
terraform plan
terraform apply

# 5. Connect
terraform output ssh_command

# 6. Tear down when finished
terraform destroy
```

### Key variables

| Variable | Purpose |
|---|---|
| `prefix` | Short name used in every resource name (validated: 3–12 lowercase characters) |
| `location` | Azure region (default `uksouth`) |
| `my_ip` | The only IP allowed to SSH in, in CIDR form (marked **sensitive**, validated) |
| `vnet_address_space` / `subnet_address_prefix` | Network ranges |
| `vm_size` / `vm_zone` | VM size and availability zone (zone validated as 1, 2 or 3) |
| `admin_username` / `ssh_public_key_path` | VM login settings |
| `tags` | Tags merged with defaults and applied to every resource |

---

## Problems I hit and how I solved them

Real deployment issues, kept here because working through them taught me more than the parts that went smoothly.

### 1. VM size unavailable: capacity restriction

**Error:** `SkuNotAvailable … Standard_B1s is currently not available in location 'uksouth'`

**Cause:** Azure had no capacity for that size in the region at the time. It wasn't a code problem. The resource group and network had already deployed successfully, so Terraform only needed to retry the VM.

**Fix:** Turned the VM size into a variable so it could be changed without editing resource blocks, then moved to a current-generation B-series v2 size.

### 2. Zone restriction on the subscription

**Investigation:** `az vm list-skus --location uksouth --size Standard_B --output table`

**Finding:** Every B-series v2 size was restricted in **availability zone 1** only, so zones 2 and 3 were usable. Azure was placing the VM in the restricted zone.

**Fix:** Added a `vm_zone` variable (with validation) and pinned the VM to an unrestricted zone.

### 3. vCPU quota of zero

**Error:** `OperationNotAllowed … exceeding approved standardBasv2Family Cores quota. Current Limit: 0`

**Cause:** Being *allowed* to use a size is not the same as having *quota* for it. The subscription had a 0 vCPU limit for that VM family in UK South.

**Investigation:** `az vm list-usage --location uksouth --output table` to find a VM family with available quota.

**Fix:** Switched to a size in a family with available quota. Requesting a quota increase through the portal was the other option.

**Lesson:** Azure VM deployments can fail for three separate reasons (regional capacity, subscription/zone restrictions, and quota), and each one needs a different diagnostic command.

### 4. Refactoring live infrastructure into modules without rebuilding it

**Risk:** Moving resources into modules changes their address in Terraform state (for example `azurerm_subnet.vm` becomes `module.network.azurerm_subnet.vm`). Without telling Terraform, it would **destroy and recreate everything**.

**Approach:**
- Refactored **one module at a time** (network first, then VM), so each change was small and easy to check.
- Used `moved {}` blocks to map old addresses to new ones.
- Required every refactor plan to show **`0 to add, 0 to change, 0 to destroy`** before applying.
- Kept the move and any real changes (such as a tag fix) in **separate applies**, so I could tell which change caused what.
- Confirmed the result with `terraform state list`.

### 5. Module input errors

**Error:** `An argument named "…" is not expected here` / `Reference to undeclared input variable`

**Lesson:** Modules are isolated. A module can't see root variables, locals or resources, so every input has to be declared in the module's own `variables.tf` *and* declared at the root if it's passed through from there. I also learned to trust `terraform validate` over editor highlighting, which can lag behind until `terraform init` registers new modules.

---

## Security considerations

- **No passwords:** the VM accepts SSH keys only (`disable_password_authentication = true`). The private key never goes near Terraform. Only the public key is read.
- **Least-privilege network access:** port 22 is open only to a single `/32` address, never `0.0.0.0/0`.
- **Sensitive values:** `my_ip` is marked `sensitive` so it is hidden in plan output and logs.
- **Nothing secret in Git:** `terraform.tfstate`, `terraform.tfstate.backup`, `*.tfvars` and `.terraform/` are all git-ignored. State files contain resource details and any sensitive values in plain text, so they are treated as secrets.
- **Cost control:** the environment is destroyed when not in use and rebuilt on demand.

---

## Roadmap

- [x] Flat configuration: resource group, network, VM
- [x] Variables everywhere, with validation and consistent tagging
- [x] Refactor into `network` and `vm` modules using `moved` blocks
- [ ] **Remote state:** Azure Storage backend with state locking
- [ ] **cloud-init:** configure the VM at boot (packages, hardening, web server)
- [ ] **Entra ID as code:** users, groups and memberships with the `azuread` provider
- [ ] **CI/CD:** GitHub Actions running `fmt`, `validate` and `plan` on pull requests, with OIDC authentication instead of stored secrets
- [ ] **Security scanning:** `tfsec` / `checkov` in the pipeline

---

## About me

I'm an IT Service Desk Analyst at a London MSP. Day to day I administer Microsoft 365 and Entra ID, hybrid on-premises Active Directory, endpoint security and patching, and I automate routine tasks with PowerShell. I'm building towards systems engineering, cloud and DevOps roles, and this repository is part of a hands-on portfolio documenting that progression.

**LinkedIn:** https://www.linkedin.com/in/ahad-khan-889880168/ · **GitHub:** ahad-khan
