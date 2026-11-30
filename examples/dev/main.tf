terraform {
  required_version = ">= 1.5.0"

  required_providers {
    oci = {
      source  = "oracle/oci"
      version = ">= 6.0.0, < 10.0.0"
    }
  }
}

provider "oci" {
  region = var.region
}

module "oke" {
  source = "../../"

  compartment_id          = var.compartment_id
  cluster_name            = var.cluster_name
  vcn_id                  = var.vcn_id
  kubernetes_version      = var.kubernetes_version
  control_plane_subnet_id = var.control_plane_subnet_id
  control_plane_is_public = var.control_plane_is_public
  control_plane_nsg_ids   = var.control_plane_nsg_ids

  service_lb_subnet_ids = var.service_lb_subnet_ids
  cni_type              = var.cni_type
  pod_subnet_ids        = var.pod_subnet_ids
  pod_nsg_ids           = var.pod_nsg_ids
  node_nsg_ids          = var.node_nsg_ids
  max_pods_per_node     = var.max_pods_per_node

  node_pool_name    = var.node_pool_name
  node_pool_size    = var.node_pool_size
  node_shape        = var.node_shape
  node_shape_config = var.node_shape_config
  node_image_id     = var.node_image_id
  ssh_public_key    = file(pathexpand(var.ssh_public_key_path))
  node_placements   = var.node_placements

  initial_node_labels = var.initial_node_labels
  cluster_addons      = var.cluster_addons
  freeform_tags       = var.freeform_tags
  defined_tags        = var.defined_tags
}

output "cluster_id" {
  description = "OCID of the OKE cluster."
  value       = module.oke.cluster_id
}

output "cluster_name" {
  description = "Name of the OKE cluster."
  value       = module.oke.cluster_name
}

output "cluster_endpoints" {
  description = "Kubernetes API endpoint information."
  value       = module.oke.cluster_endpoints
}

output "node_pool_id" {
  description = "OCID of the worker node pool."
  value       = module.oke.node_pool_id
}
