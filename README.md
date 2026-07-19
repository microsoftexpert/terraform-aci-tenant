# 💙 Cisco ACI **Tenant** Terraform Module

> Manage a Cisco ACI **tenant** — the root policy container (class `fvTenant`, DN `uni/tn-{name}`) that every VRF, bridge domain, application profile, contract, and filter composes under — as a typed, secure-by-default building block targeting `CiscoDevNet/aci ~> 2.20`.

![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.3.0-7B42BC?logo=terraform&logoColor=white)
![Provider](https://img.shields.io/badge/CiscoDevNet%2Faci-~%3E%202.20-00BCEB?logo=cisco&logoColor=white)
![Module Version](https://img.shields.io/badge/module-v1.0.0-1F6FEB)
![Type](https://img.shields.io/badge/type-standalone-8957E5)
![Resources](https://img.shields.io/badge/resources-1-2E7D32)

## 🧩 Overview

This module manages a single ACI tenant and its metadata tail as one coherent, secure-by-default unit:

- 🏢 **The tenant** (`aci_tenant.this`) — the top-level policy container in the ACI Management Information Tree (MIT), addressed by the Distinguished Name `uni/tn-{name}`.
- 🏷️ **The ACI metadata tail** — `annotation` (preserved as `orchestrator:terraform` so Terraform-managed objects are identifiable in APIC), `name_alias`, and `description`, plus `owner_key` / `owner_tag` and the `annotations` / `tags` key-value lists.
- 🔗 **A typed monitoring-policy relation** — an optional `relation_to_monitoring_policy` that binds the tenant to a monitoring policy by name.
- 🔑 **Scope, not credentials** — the tenant is a fabric-root object with no parent DN; authentication and the APIC URL are the caller's provider concern and are never module variables.

> 💡 **Why it matters:** the tenant is the anchor of the entire tenant-scoped policy model — VRFs, bridge domains, EPGs, contracts, and filters all live under its DN. A consistent, identifiable, least-privilege tenant is the foundation every downstream module wires into through its `tenant_dn` input.

## ❤️ Support this project

If these Terraform modules have been helpful to you or your organization, I'd appreciate your support
in any of the following ways:

- ⭐ **Star this repository** to help others discover this Terraform module.
- 🤝 **Connect with me on LinkedIn:** [linkedin.com/in/microsoftexpert](https://www.linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee:** [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

Whether it's a star, a professional connection, or a coffee, every gesture helps keep these modules
actively maintained and continually improving. Thank you for being part of the community!

## 🗺️ Where this fits in the family

```mermaid
graph LR
  apic["Cisco APIC fabric (provider auth, out of band)"]:::ext
  tenant["terraform-aci-tenant (this module)"]:::this
  fv["aci_tenant - class fvTenant - DN uni/tn-{name}"]:::keystone
  vrf["terraform-aci-vrf"]:::sib
  bd["terraform-aci-bridge-domain"]:::sib
  ap["terraform-aci-application-profile"]:::sib
  ct["terraform-aci-contract"]:::sib
  flt["terraform-aci-filter"]:::sib
  mon["terraform-aci-monitoring-policy"]:::sib

  apic -->|"provider configured by caller"| tenant
  tenant -->|"manages"| fv
  tenant -->|"tenant_dn"| vrf
  tenant -->|"tenant_dn"| bd
  tenant -->|"tenant_dn"| ap
  tenant -->|"tenant_dn"| ct
  tenant -->|"tenant_dn"| flt
  tenant -->|"tenant_dn"| mon

  classDef this fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef keystone fill:#0D274D,color:#fff,stroke:#0D274D;
  classDef sib fill:#f5f5f5,color:#333,stroke:#cccccc;
  classDef ext fill:#eeeeff,color:#333,stroke:#9999ff;
```

The tenant is the root object of the tenant-scoped policy model. It takes no parent DN and emits an `id` (its DN, `uni/tn-{name}`) that VRFs, bridge domains, application profiles, contracts, filters, and monitoring policies all consume as their `tenant_dn` input.

## 🧬 What this module builds

```mermaid
graph TD
  n["tenant.name (required, immutable)"]:::in
  meta["annotation / name_alias / description / owner_key / owner_tag"]:::in
  at["annotations / tags (key/value maps)"]:::in
  rel["relation_to_monitoring_policy (typed)"]:::in
  this["aci_tenant.this (keystone, fvTenant)"]:::this
  oid["output: id (DN uni/tn-{name})"]:::out
  onm["output: name"]:::out

  n --> this
  meta --> this
  at --> this
  rel --> this
  this --> oid
  this --> onm

  classDef this fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef in fill:#f5f5f5,color:#333,stroke:#cccccc;
  classDef out fill:#eeeeff,color:#333,stroke:#9999ff;
```

**Resource inventory**

| Resource | Name | Cardinality | Role |
|---|---|---|---|
| `aci_tenant` | `this` | 1 (keystone) | The tenant / root policy container (`fvTenant`). |

## ✅ Provider / Versions

| Requirement | Value |
|---|---|
| Terraform | `>= 1.3.0` (uses `optional()` object defaults) |
| Provider | `CiscoDevNet/aci ~> 2.20` |
| Provider block | **None in this module** — the caller configures and authenticates the provider (username/password, X.509 signature, or login domain) out of band. |
| Scope | None — the tenant is a fabric-root object (no parent DN). |

**Schema notes that bite** (verified against the live provider schema):

- 🔒 **`tenant.name` is immutable.** Changing it forces replacement — a brand-new tenant, and everything created under its DN goes with it. Treat renames as migrations.
- ℹ️ **`aci_tenant` is a migrated (plugin-framework) resource** in this provider line. `annotations` and `tags` are typed `{ key, value }` lists and `relation_to_monitoring_policy` is a typed nested attribute — all assigned with `=`, not as HCL `block {}` stanzas.
- ⚠️ **`annotation` (singular) and `annotations` (plural) are different fields.** `annotation` is the single orchestrator marker (defaults to `orchestrator:terraform`); `annotations` is the separate user-defined tagAnnotation list. This module manages both.
- ℹ️ **Classic relations are retained but unused here.** The provider still exposes flat `relation_fv_rs_tenant_mon_pol` and `relation_fv_rs_tn_deny_rule` attributes from before migration; this module uses the migrated typed `relation_to_monitoring_policy` and leaves the classic attributes to the provider.
- ℹ️ **`id` is the DN** (`uni/tn-{name}`), computed by APIC at create. It is the value downstream modules consume as `tenant_dn`.
- ⚠️ **`validate_relation_dn` (provider default `true`)** means a `relation_to_monitoring_policy` pointing at a monitoring policy that does not yet exist will fail at apply — create the policy first, or wire it by reference.

## 🔑 Required APIC Roles & Privileges

Scope the caller's APIC login to the least privilege this module needs:

- **Create / delete a tenant:** the `admin` role (or a custom role with tenant-management **write** privilege) in the security domain that will govern the tenant. Standing up a brand-new tenant is a fabric-scoped action, typically performed by an administrator whose role spans the `all` security domain.
- **Day-2 management of an existing tenant:** can be delegated to the `tenant-admin` role **write**-scoped to the tenant's own security domain.
- **Referenced monitoring policy:** **read** on the monitoring policy targeted by `relation_to_monitoring_policy`.

The module never sees a credential — authentication is a provider/caller concern supplied out of band (e.g. `ACI_USERNAME` / `ACI_PASSWORD`, or `ACI_PRIVATE_KEY` / `ACI_CERT_NAME` for signature-based auth).

## Cisco ACI Prerequisites

- A reachable Cisco APIC (`ACI_URL`) whose version is compatible with the `~> 2.20` provider, with the provider configured and authenticated by the caller.
- In production, the provider should be configured with `insecure = false` and proper CA trust — the provider's own default (`insecure = true`, skip TLS verification) is not a safe steady state.
- A security domain to own the tenant if you are delegating day-2 management to a `tenant-admin` role.
- If you set `relation_to_monitoring_policy`, the referenced monitoring policy must exist (or be created in the same configuration) so the provider's DN validation passes.

## 📁 Module Structure

```
terraform-aci-tenant/
├── providers.tf     # terraform{} + required_providers (aci ~> 2.20); no provider block
├── variables.tf     # the tenant object — deeply typed, secure defaults, heredoc schema, validations
├── main.tf          # aci_tenant.this (keystone) + metadata tail + typed monitoring relation
├── outputs.tf       # id (the DN) first, then name
├── README.md        # this document
├── SCOPE.md         # cross-module contract (scope, consumes/emits, roles, prerequisites)
├── LICENSE          # MIT
└── .gitignore       # canonical library ignore set
```

## ⚙️ Quick Start

```hcl
# The caller configures the provider (authentication is out of band).
provider "aci" {
  # username / password, or private_key + cert_name for signature auth;
  # url = "https://apic.example.com"; set insecure = false in production.
}

module "tenant" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-tenant.git?ref=v1.0.0"

  tenant = {
    name        = "core-prod"
    description = "Core production tenant"
  }
}

output "tenant_dn" {
  value = module.tenant.id # pass this as tenant_dn to VRF, bridge-domain, contract, ... modules
}
```

## 🔌 Cross-Module Contract

**Consumes**

| Input | Type | Typical source |
|---|---|---|
| `tenant` | `object({...})` | caller (tenant name + metadata tail + optional monitoring relation) |

**Emits**

| Output | Description | Consumed by |
|---|---|---|
| `id` | Tenant DN (`uni/tn-{name}`) — primary reference | vrf, bridge-domain, application-profile, contract, filter, monitoring-policy — any tenant-scoped module (as `tenant_dn`) |
| `name` | Tenant name | composition / audit |

## 📚 Example Library

<details><summary><strong>1 · Minimal — a tenant with secure defaults</strong></summary>

```hcl
module "tenant" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-tenant.git?ref=v1.0.0"

  tenant = {
    name = "core-prod"
  }
}
```

> 💡 The minimal call creates only the tenant. `annotation` is preserved as `orchestrator:terraform`, so the object is identifiable as Terraform-managed in APIC, and no permissive posture is introduced.
</details>

<details><summary><strong>2 · Description and GUI alias</strong></summary>

```hcl
module "tenant" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-tenant.git?ref=v1.0.0"

  tenant = {
    name        = "core-prod"
    name_alias  = "Production"
    description = "Core production tenant — owned by the network platform team"
  }
}
```

> ℹ️ `name_alias` is a display alias shown in the APIC GUI; `name` remains the immutable identity encoded in the DN.
</details>

<details><summary><strong>3 · A custom annotation marker</strong></summary>

```hcl
module "tenant" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-tenant.git?ref=v1.0.0"

  tenant = {
    name       = "core-prod"
    annotation = "orchestrator:terraform:platform-team"
  }
}
```

> 🔒 Keep the `orchestrator:terraform` prefix so Terraform-managed objects stay identifiable in APIC. This suite defaults `annotation` to `orchestrator:terraform`; override it only to extend, not to erase, that marker.
</details>

<details><summary><strong>4 · User metadata via the annotations (tagAnnotation) list</strong></summary>

```hcl
module "tenant" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-tenant.git?ref=v1.0.0"

  tenant = {
    name = "core-prod"
    annotations = {
      "cost-center" = "CC-4021"
      "environment" = "production"
      "owner"       = "network-platform"
    }
  }
}
```

> ℹ️ `annotations` is given as an ergonomic `{ key = value }` map and rendered as the ACI `tagAnnotation` `{key, value}` list. Keys are unique by construction.
</details>

<details><summary><strong>5 · Classification tags (tagTag) list</strong></summary>

```hcl
module "tenant" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-tenant.git?ref=v1.0.0"

  tenant = {
    name = "core-prod"
    tags = {
      "tier"    = "gold"
      "pci"     = "in-scope"
    }
  }
}
```

> ℹ️ `tags` maps to the ACI `tagTag` list — use it for classification/labeling distinct from the free-form `annotations`.
</details>

<details><summary><strong>6 · Ownership and correlation keys</strong></summary>

```hcl
module "tenant" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-tenant.git?ref=v1.0.0"

  tenant = {
    name      = "core-prod"
    owner_key = "cmdb-8842"
    owner_tag = "provisioned-by-network-automation"
  }
}
```

> ℹ️ `owner_key` and `owner_tag` let external systems correlate this object with their own records — neither carries security posture.
</details>

<details><summary><strong>7 · A typed monitoring-policy relation</strong></summary>

```hcl
module "tenant" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-tenant.git?ref=v1.0.0"

  tenant = {
    name = "core-prod"
    relation_to_monitoring_policy = {
      monitoring_policy_name = "prod-monitoring"
    }
  }
}
```

> ⚠️ The referenced monitoring policy must exist (or be created in the same apply). With the provider's `validate_relation_dn` default of `true`, a dangling relation fails at apply — fix the missing policy rather than disabling validation.
</details>

<details><summary><strong>8 · A fully-annotated tenant (all metadata)</strong></summary>

```hcl
module "tenant" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-tenant.git?ref=v1.0.0"

  tenant = {
    name        = "core-prod"
    name_alias  = "Production"
    description = "Core production tenant"
    owner_key   = "cmdb-8842"
    owner_tag   = "network-automation"
    annotations = { "cost-center" = "CC-4021", "environment" = "production" }
    tags        = { "tier" = "gold" }
  }
}
```

</details>

<details><summary><strong>9 · Least-privilege operating model (documentation variant)</strong></summary>

```hcl
# Configure the provider with a login scoped to tenant management only —
# not a fabric-wide admin — for day-2 changes to an existing tenant.
provider "aci" {
  # username    = "svc-tenant-admin"   # a tenant-admin role, write-scoped to
  #                                     # this tenant's security domain
  # private_key = var.apic_private_key  # signature auth avoids login-rate limits
  # cert_name   = "terraform-cert"
  # url         = "https://apic.example.com"
  # insecure    = false
}

module "tenant" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-tenant.git?ref=v1.0.0"
  tenant = { name = "core-prod" }
}
```

> 🔒 Creating a tenant is a fabric-scoped action; once it exists, delegate ongoing management to a `tenant-admin` role scoped to the tenant's security domain. Prefer signature-based (X.509) auth for automation to avoid APIC login-rate thresholds.
</details>

<details><summary><strong>10 · Many tenants from one definition (caller-side for_each)</strong></summary>

```hcl
locals {
  tenants = {
    "core-prod"    = { name = "core-prod", description = "Core production" }
    "core-nonprod" = { name = "core-nonprod", description = "Core non-production" }
    "shared-svcs"  = { name = "shared-svcs", description = "Shared services" }
  }
}

module "tenants" {
  source   = "git::https://github.com/microsoftexpert/terraform-aci-tenant.git?ref=v1.0.0"
  for_each = local.tenants

  tenant = each.value
}

output "tenant_dns" {
  value = { for k, m in module.tenants : k => m.id }
}
```

> 💡 Instantiate the module with `for_each` to manage a fleet of tenants from a single, auditable map.
</details>

<details><summary><strong>11 · Reading outputs for downstream wiring</strong></summary>

```hcl
module "tenant" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-tenant.git?ref=v1.0.0"
  tenant = { name = "core-prod" }
}

output "tenant_dn"   { value = module.tenant.id }   # uni/tn-core-prod
output "tenant_name" { value = module.tenant.name }
```

</details>

<details><summary><strong>12 · Wiring the tenant DN into a VRF</strong></summary>

```hcl
module "tenant" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-tenant.git?ref=v1.0.0"
  tenant = { name = "core-prod" }
}

module "vrf" {
  source     = "git::https://github.com/microsoftexpert/terraform-aci-vrf.git?ref=v1.0.0"
  tenant_dn  = module.tenant.id # <-- the tenant's DN becomes the VRF's parent
  vrf        = { name = "core-vrf" }
}
```

</details>

<details><summary><strong>13 · Wiring the tenant DN into a bridge domain and application profile</strong></summary>

```hcl
module "tenant" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-tenant.git?ref=v1.0.0"
  tenant = { name = "core-prod" }
}

module "bd" {
  source        = "git::https://github.com/microsoftexpert/terraform-aci-bridge-domain.git?ref=v1.0.0"
  tenant_dn     = module.tenant.id
  bridge_domain = { name = "app-bd" }
}

module "ap" {
  source              = "git::https://github.com/microsoftexpert/terraform-aci-application-profile.git?ref=v1.0.0"
  tenant_dn           = module.tenant.id
  application_profile = { name = "payments" }
}
```

</details>

<details><summary><strong>14 · 🏗️ End-to-end composition — tenant → VRF → bridge domain → EPG → contract</strong></summary>

```hcl
provider "aci" {
  # configured + authenticated by the caller; insecure = false in production
}

# 1) The keystone tenant — the root everything nests under.
module "tenant" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-tenant.git?ref=v1.0.0"
  tenant = { name = "core-prod", description = "Core production tenant" }
}

# 2) A VRF in the tenant.
module "vrf" {
  source    = "git::https://github.com/microsoftexpert/terraform-aci-vrf.git?ref=v1.0.0"
  tenant_dn = module.tenant.id
  vrf       = { name = "core-vrf" }
}

# 3) A bridge domain bound to the VRF.
module "bd" {
  source        = "git::https://github.com/microsoftexpert/terraform-aci-bridge-domain.git?ref=v1.0.0"
  tenant_dn     = module.tenant.id
  bridge_domain = { name = "app-bd", relation_to_vrf = { vrf_name = "core-vrf" } }
  subnets       = { "10.0.1.1/24" = { ip = "10.0.1.1/24" } }
}

# 4) An application profile + EPG (from the application-profile / application-epg modules).
module "ap" {
  source              = "git::https://github.com/microsoftexpert/terraform-aci-application-profile.git?ref=v1.0.0"
  tenant_dn           = module.tenant.id
  application_profile = { name = "payments" }
}

# 5) A contract in the same tenant, wired to EPGs elsewhere.
module "contract" {
  source    = "git::https://github.com/microsoftexpert/terraform-aci-contract.git?ref=v1.0.0"
  tenant_dn = module.tenant.id
  contract  = { name = "web-to-app" }
}

output "tenant_dn" { value = module.tenant.id }
```

> 🏗️ One tenant in; a fully-scoped tenant policy tree out. Every sibling module takes `module.tenant.id` as its `tenant_dn` — the tenant is the single source of identity for the whole tenant-scoped model.
</details>

## 📥 Inputs

| Name | Type | Required | Default | Description |
|---|---|:--:|---|---|
| `tenant` | `object({...})` | ✅ | — | The tenant: `name` (required, immutable) plus the metadata tail and an optional typed monitoring relation. |

<details><summary><strong>Full input schema (from <code>variables.tf</code>)</strong></summary>

```hcl
variable "tenant" {
  type = object({
    name        = string                                     # REQUIRED, immutable (force-new), 1-64 chars
    annotation  = optional(string, "orchestrator:terraform") # ACI annotation marker (kept identifiable)
    name_alias  = optional(string, null)                     # GUI display alias
    description = optional(string, null)                     # free-form description
    owner_key   = optional(string, null)                     # client correlation key
    owner_tag   = optional(string, null)                     # client correlation tag
    annotations = optional(map(string), {})                  # tagAnnotation {key,value} pairs as a {key = value} map
    tags        = optional(map(string), {})                  # tagTag {key,value} pairs as a {key = value} map
    relation_to_monitoring_policy = optional(object({        # typed relation fvRsTenantMonPol, by name
      monitoring_policy_name = string
    }), null)
  })
  # validation: name is 1-64 chars and matches ^[a-zA-Z0-9_.:-]+$ (ACI naming rules)
}
```

</details>

## 🧾 Outputs

| Output | Description | Notes |
|---|---|---|
| `id` | Tenant Distinguished Name (`uni/tn-{name}`) | Primary cross-module reference — pass as `tenant_dn`. |
| `name` | Tenant name | For composition / audit. |

## 🧠 Architecture Notes

- **One keystone, no children.** `aci_tenant.this` is the single resource. The tenant is a container; the objects that live under it (VRFs, bridge domains, EPGs, contracts) are owned by their own modules and reference this tenant by DN — keeping each module small and composable along the MIT.
- **Migrated (plugin-framework) shape.** `annotations`, `tags`, and `relation_to_monitoring_policy` are typed attributes, not HCL blocks. The module accepts `annotations` / `tags` as `{ key = value }` maps and converts each to the provider's `[{ key, value }]` list form — ergonomic for callers, faithful to the schema for the provider.
- **Unmanaged when empty.** When `annotations` / `tags` are empty the module passes `null` rather than an empty list, so it never fights provider-computed state or produces a spurious diff.
- **Immutable identity.** `tenant.name` is force-new: a rename destroys and recreates the tenant (and, server-side, everything under its DN). The two `validation` blocks reject names that violate the ACI length/character rules at plan time, not apply time.
- **Secure by omission.** The minimal call preserves the `orchestrator:terraform` annotation and sets no relations — nothing permissive is created by default.

## 🧱 Design Principles

| Concern | Secure default | How to opt out (deliberately) |
|---|---|---|
| `tenant.annotation` | `orchestrator:terraform` — Terraform-managed objects stay identifiable in APIC | Extend the marker (e.g. add a team suffix); do not blank it. |
| `annotations` / `tags` | `{}` — no user metadata managed, no spurious diffs | Populate the maps explicitly. |
| `relation_to_monitoring_policy` | `null` — no relation forced | Set it to bind a monitoring policy by name. |
| Transport (provider) | This suite instructs callers to set `insecure = false` with CA trust | The provider default is `insecure = true`; do not keep it as a steady state. |
| Secrets | None accepted or emitted | n/a — the tenant carries no secret material; credentials are provider config. |

## 🚀 Runbook

```bash
# From the module directory (offline, no credentials, no backend):
terraform init -backend=false
terraform validate
terraform fmt -check
```

- Pin the module by immutable tag: `?ref=v1.0.0` — never a branch.
- This module is plan-only from the library's perspective. A human runs `terraform plan` / `apply` against a sub-production APIC from their own pipeline, with a login scoped to the permissions above. No cloud apply happens here.

## 🧪 Testing

The offline proof gate for this module:

- ✅ `terraform validate` — parses the module, resolves the `tenant` object type, runs the two `name` validations, and confirms every argument exists in the provider schema.
- ✅ `terraform fmt -check` — canonical formatting.
- ⛔ **Not exercised offline** (only a real `plan` / `apply` against an APIC covers these): DN validation of `relation_to_monitoring_policy` (server-side `validate_relation_dn`), APIC-side name-collision checks, and the computed DN returned as `id`.

## 💬 Example Output

```text
$ terraform output
id   = "uni/tn-core-prod"
name = "core-prod"
```

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `tenant.name must be 1-64 characters` | Name is empty or too long | Use a 1-64 character name. |
| `tenant.name may contain only letters, digits, and the characters _ . : -` | Name has spaces or unsupported characters | Remove spaces/special characters (ACI naming rules). |
| Changing `name` wants to destroy/recreate the tenant | `tenant.name` is immutable (force-new) | Treat a rename as a migration; expect the tenant and its children to be replaced. |
| Apply fails validating the monitoring-policy relation | `relation_to_monitoring_policy` targets a policy that does not exist | Create the monitoring policy first (or in the same apply); do not disable `validate_relation_dn`. |
| `Post ... 401` / authentication error | Provider not configured or wrong credentials | Configure the `aci` provider with valid credentials and `url`; prefer signature auth for automation. |
| TLS verification error against the APIC | `insecure = false` (correct) but no CA trust | Install the APIC's CA chain in the caller's trust store rather than reverting to `insecure = true`. |

## 🔗 Related Docs

- Cisco ACI provider — [`aci_tenant`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/tenant)
- Cisco ACI provider — [provider configuration & authentication](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs)
- Cisco APIC object model — class `fvTenant` (the tenant policy container).
- Sibling modules: `terraform-aci-vrf`, `terraform-aci-bridge-domain`, `terraform-aci-application-profile`, `terraform-aci-application-epg`, `terraform-aci-contract`, `terraform-aci-filter`, `terraform-aci-monitoring-policy`.
- This module's `SCOPE.md` — the cross-module contract.

---

> 💙 *"Infrastructure as Code should be standardized, consistent, and secure."*
