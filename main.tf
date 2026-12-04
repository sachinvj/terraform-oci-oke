resource "oci_containerengine_cluster" "this" {
  compartment_id     = var.compartment_id
  kubernetes_version = var.kubernetes_version
  name               = var.cluster_name
  vcn_id             = var.vcn_id
  type               = var.cluster_type

  cluster_pod_network_options {
    cni_type = var.cni_type
  }

  endpoint_config {
    subnet_id            = var.control_plane_subnet_id
    is_public_ip_enabled = var.control_plane_is_public
    nsg_ids              = var.control_plane_nsg_ids
  }

  options {
    service_lb_subnet_ids = var.service_lb_subnet_ids

    kubernetes_network_config {
      pods_cidr     = var.pods_cidr
      services_cidr = var.services_cidr
    }
  }

  freeform_tags = var.freeform_tags
  defined_tags  = var.defined_tags

  lifecycle {
    precondition {
      condition     = trimspace(var.control_plane_subnet_id) != ""
      error_message = "control_plane_subnet_id must be a non-empty subnet OCID."
    }
    ignore_changes = [
      defined_tags["Oracle-Tags.CreatedBy"],
      defined_tags["Oracle-Tags.CreatedOn"]
    ]
  }
}

resource "oci_containerengine_node_pool" "this" {
  cluster_id         = oci_containerengine_cluster.this.id
  compartment_id     = var.compartment_id
  name               = var.node_pool_name
  kubernetes_version = var.kubernetes_version
  node_shape         = var.node_shape
  ssh_public_key     = trimspace(file(pathexpand(var.ssh_public_key)))

  node_source_details {
    image_id    = var.node_image_id
    source_type = "IMAGE"
  }

  node_config_details {
    size    = var.node_pool_size
    nsg_ids = var.node_nsg_ids

    dynamic "placement_configs" {
      for_each = var.node_placements
      content {
        availability_domain = placement_configs.value.availability_domain
        subnet_id           = placement_configs.value.subnet_id
      }
    }

    dynamic "node_pool_pod_network_option_details" {
      for_each = var.cni_type == "OCI_VCN_IP_NATIVE" ? [1] : []
      content {
        cni_type          = var.cni_type
        pod_subnet_ids    = var.pod_subnet_ids
        pod_nsg_ids       = var.pod_nsg_ids
        max_pods_per_node = var.max_pods_per_node
      }
    }

    freeform_tags = var.freeform_tags
    defined_tags  = var.defined_tags
  }

  dynamic "node_shape_config" {
    for_each = var.node_shape_config == null ? [] : [var.node_shape_config]
    content {
      ocpus         = node_shape_config.value.ocpus
      memory_in_gbs = node_shape_config.value.memory_in_gbs
    }
  }

  dynamic "initial_node_labels" {
    for_each = var.initial_node_labels
    content {
      key   = initial_node_labels.key
      value = initial_node_labels.value
    }
  }

  freeform_tags = var.freeform_tags
  defined_tags  = var.defined_tags
  lifecycle {
    ignore_changes = [
      defined_tags["Oracle-Tags.CreatedBy"],
      defined_tags["Oracle-Tags.CreatedOn"]
    ]
  }
}

resource "oci_containerengine_addon" "this" {
  for_each = var.cluster_addons

  addon_name                       = each.key
  cluster_id                       = oci_containerengine_cluster.this.id
  version                          = each.value.version
  override_existing                = each.value.override_existing
  remove_addon_resources_on_delete = each.value.remove_addon_resources_on_delete

  dynamic "configurations" {
    for_each = each.value.configurations
    content {
      key   = configurations.key
      value = configurations.value
    }
  }

  lifecycle {
    precondition {
      condition     = var.cluster_type == "ENHANCED_CLUSTER"
      error_message = "OKE-managed add-ons require an Enhanced cluster."
    }
  }
}
