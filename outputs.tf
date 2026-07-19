output "id" {
  description = <<-EOT
    Distinguished Name (DN) of the tenant — uni/tn-{name}. This is the primary
    cross-module reference: pass it as `tenant_dn` to child modules (VRF, bridge
    domain, application profile, contract, filter, monitoring policy).
  EOT
  value       = aci_tenant.this.id
}

output "name" {
  description = "The tenant name (fvTenant.name)."
  value       = aci_tenant.this.name
}
