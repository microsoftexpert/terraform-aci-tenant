# ── Keystone: the tenant ───────────────────────────────────────────────────────
# The tenant (fvTenant) is the root policy container; its id is the Distinguished
# Name (DN) uni/tn-{name} that every child object (VRF, bridge domain, application
# profile, contract, filter, …) composes under. `name` is immutable — a change
# forces a new tenant.
resource "aci_tenant" "this" {
  name = var.tenant.name

  annotation  = var.tenant.annotation
  name_alias  = var.tenant.name_alias
  description = var.tenant.description
  owner_key   = var.tenant.owner_key
  owner_tag   = var.tenant.owner_tag

  # ACI metadata lists (tagAnnotation / tagTag). Accepted as {key = value} maps for
  # ergonomics and converted to the provider's {key, value} object shape. Left
  # unmanaged (null) when empty so the module never fights provider-computed state.
  annotations = length(var.tenant.annotations) > 0 ? [
    for k, v in var.tenant.annotations : { key = k, value = v }
  ] : null
  tags = length(var.tenant.tags) > 0 ? [
    for k, v in var.tenant.tags : { key = k, value = v }
  ] : null

  # Typed relation to a monitoring policy (fvRsTenantMonPol), by name. Null leaves
  # the relation at the provider default.
  relation_to_monitoring_policy = var.tenant.relation_to_monitoring_policy == null ? null : {
    monitoring_policy_name = var.tenant.relation_to_monitoring_policy.monitoring_policy_name
  }
}
