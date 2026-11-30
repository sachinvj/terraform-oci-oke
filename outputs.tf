output "cluster_id" {
  description = "OCID of the OKE cluster."
  value       = oci_containerengine_cluster.this.id
}

output "cluster_name" {
  description = "Name of the OKE cluster."
  value       = oci_containerengine_cluster.this.name
}

output "cluster_endpoints" {
  description = "Kubernetes API endpoint information returned by OCI."
  value       = oci_containerengine_cluster.this.endpoints
}

output "node_pool_id" {
  description = "OCID of the managed node pool."
  value       = oci_containerengine_node_pool.this.id
}

output "node_pool_name" {
  description = "Name of the managed node pool."
  value       = oci_containerengine_node_pool.this.name
}

output "addon_ids" {
  description = "Map of configured OKE add-on names to their Terraform resource IDs."
  value       = { for name, addon in oci_containerengine_addon.this : name => addon.id }
}
