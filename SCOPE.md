# SCOPE.md — terraform-aci-tenant

## Design intent

This module manages a single Cisco ACI **tenant** (`aci_tenant`, class `fvTenant`, DN `uni/tn-{name}`) —
the top-level policy container in the ACI Management Information Tree. A tenant owns no configuration of its
own beyond identity and metadata; its purpose is to be the root under which VRFs, bridge domains,
application profiles, contracts, and filters are created. This module keeps that root small, identifiable
(the `orchestrator:terraform` annotation is preserved), and secure by default, and emits the tenant DN that
every tenant-scoped module composes under.

## In scope

- `aci_tenant.this` — the tenant (single keystone). Includes the metadata tail (`annotation`, `name_alias`,
  `description`, `owner_key`, `owner_tag`), the `annotations` / `tags` key-value lists, and the typed
  `relation_to_monitoring_policy`.

## Out of scope / consumed by DN

- Everything created **under** the tenant — VRFs (`terraform-aci-vrf`), bridge domains
  (`terraform-aci-bridge-domain`), application profiles/EPGs, contracts, filters, monitoring policies — is
  owned by its own module and consumes this tenant's `id` (DN) as `tenant_dn`.
- Any monitoring policy referenced by `relation_to_monitoring_policy` is owned by its own module and
  consumed by name.

## Consumes

| Input | Type | Source module |
|---|---|---|
| `tenant` | `object({ name, annotation, name_alias, description, owner_key, owner_tag, annotations, tags, relation_to_monitoring_policy })` | caller |

The tenant is a fabric-root object — it takes **no** parent DN, and it never takes credentials or the APIC
URL (those are provider/caller configuration).

## 🔑 Required APIC Roles & Privileges

- **Create / delete a tenant:** the `admin` role (or a custom role with tenant-management **write**
  privilege) in the security domain that will govern the tenant. Standing up a brand-new tenant is a
  fabric-scoped action.
- **Day-2 management:** may be delegated to the `tenant-admin` role **write**-scoped to the tenant's own
  security domain.
- **Referenced monitoring policy:** **read** on any policy targeted by `relation_to_monitoring_policy`.

## Cisco ACI Prerequisites

- A reachable APIC (`ACI_URL`) whose version is compatible with the `~> 2.20` provider, configured and
  authenticated by the caller (never in this module).
- In production, the provider set with `insecure = false` and proper CA trust (the provider default
  `insecure = true` is not a safe steady state).
- A security domain to own the tenant if delegating day-2 management.
- Any monitoring policy referenced by `relation_to_monitoring_policy` must exist so the provider's DN
  validation passes.

## Emits

| Output | Description | Consumed by |
|---|---|---|
| `id` | Tenant DN (`uni/tn-{name}`) | vrf, bridge-domain, application-profile, contract, filter, monitoring-policy — any tenant-scoped module (as `tenant_dn`) |
| `name` | Tenant name | composition / audit |

## Provider gotchas

- `name` is immutable (force-new) — a change replaces the tenant and, server-side, everything under its DN.
- `aci_tenant` is a migrated (plugin-framework) resource: `annotations` / `tags` are typed `{key, value}`
  lists and `relation_to_monitoring_policy` is a typed nested attribute (assigned with `=`, not a block).
  The provider also retains classic flat `relation_fv_rs_*` attributes from before migration; this module
  uses the migrated typed relation and leaves the classic attributes to the provider.
- `annotation` (singular, the orchestrator marker) and `annotations` (plural, the tagAnnotation list) are
  distinct fields — both are managed here.
- `validate_relation_dn` (provider default `true`) fails apply if `relation_to_monitoring_policy` points at
  a policy that does not exist.
- Password authentication is subject to APIC login-rate thresholds; signature-based (X.509) auth is
  preferred for automation.

## Design decisions

- Per this module suite's standalone-keystone convention, the single resource is `aci_tenant.this` and the
  tenant `id` (its DN) is emitted first for cross-module wiring.
- Per this suite's secure-by-default convention, the minimal call preserves the `orchestrator:terraform`
  annotation, manages no user metadata, and forces no relations — nothing permissive by omission.
- Per this suite's type-is-the-contract convention, `annotations` / `tags` are accepted as `{key = value}`
  maps (unique keys by construction) and converted to the provider's list shape, and `name` is
  length/character validated at plan time.
- Per this suite's scope convention, the tenant takes no parent DN and no provider configuration — scope is
  the object's own DN, and authentication is the caller's concern.
