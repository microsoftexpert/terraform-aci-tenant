variable "tenant" {
  description = <<-EOT
    The ACI tenant to manage (resource aci_tenant, class fvTenant, DN uni/tn-{name}).

    A tenant is the top-level container for application, networking, and security
    policy in the ACI policy model — VRFs, bridge domains, application profiles,
    contracts, and filters all compose under its Distinguished Name. The
    minimal call (only `name`) produces the safe object: the Terraform
    orchestrator annotation is preserved so the object is identifiable in APIC,
    and no permissive posture is introduced.

    object({
      name        = string                                     # REQUIRED. Tenant name; immutable — a change forces replacement. 1-64 chars.
      annotation  = optional(string, "orchestrator:terraform") # ACI annotation marker; preserved so Terraform-managed objects are identifiable in APIC.
      name_alias  = optional(string, null)                     # Display alias shown in the APIC GUI.
      description = optional(string, null)                     # Free-form description.
      owner_key   = optional(string, null)                     # Client key for entity correlation.
      owner_tag   = optional(string, null)                     # Client tag (e.g. who/what created the object).
      annotations = optional(map(string), {})                  # ACI tagAnnotation {key,value} pairs, given as a {key = value} map. Empty manages none.
      tags        = optional(map(string), {})                  # ACI tagTag {key,value} pairs, given as a {key = value} map. Empty manages none.
      relation_to_monitoring_policy = optional(object({        # Typed relation (fvRsTenantMonPol) to a monitoring policy in this tenant, by name.
        monitoring_policy_name = string
      }), null)
    })
  EOT

  type = object({
    name        = string
    annotation  = optional(string, "orchestrator:terraform")
    name_alias  = optional(string, null)
    description = optional(string, null)
    owner_key   = optional(string, null)
    owner_tag   = optional(string, null)
    annotations = optional(map(string), {})
    tags        = optional(map(string), {})
    relation_to_monitoring_policy = optional(object({
      monitoring_policy_name = string
    }), null)
  })

  validation {
    condition     = length(var.tenant.name) >= 1 && length(var.tenant.name) <= 64
    error_message = "tenant.name must be 1-64 characters (the ACI managed-object name limit)."
  }

  validation {
    condition     = can(regex("^[a-zA-Z0-9_.:-]+$", var.tenant.name))
    error_message = "tenant.name may contain only letters, digits, and the characters _ . : - (ACI naming rules; no spaces)."
  }
}
