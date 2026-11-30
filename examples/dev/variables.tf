variable "region" {
  description = "OCI region identifier."
  type        = string
}

variable "compartment_id" { type = string }
variable "cluster_name" { type = string }
variable "vcn_id" { type = string }
variable "kubernetes_version" { type = string }
variable "control_plane_subnet_id" { type = string }

variable "control_plane_is_public" {
  type    = bool
  default = false
}

variable "control_plane_nsg_ids" {
  type    = list(string)
  default = []
}

variable "service_lb_subnet_ids" {
  type    = list(string)
  default = []
}

variable "cni_type" {
  type    = string
  default = "OCI_VCN_IP_NATIVE"
}

variable "pod_subnet_ids" {
  type    = list(string)
  default = []
}

variable "pod_nsg_ids" {
  type    = list(string)
  default = []
}

variable "node_nsg_ids" {
  type    = list(string)
  default = []
}

variable "max_pods_per_node" {
  type    = number
  default = 31
}

variable "node_pool_name" { type = string }

variable "node_pool_size" {
  type    = number
  default = 2
}

variable "node_shape" { type = string }

variable "node_shape_config" {
  type = object({
    ocpus         = number
    memory_in_gbs = number
  })
  default = null
}

variable "node_image_id" { type = string }

variable "ssh_public_key_path" {
  description = "Local path to the SSH public key used for worker nodes."
  type        = string
}

variable "node_placements" {
  type = list(object({
    availability_domain = string
    subnet_id           = string
  }))
}

variable "initial_node_labels" {
  type    = map(string)
  default = {}
}

variable "cluster_addons" {
  type = map(object({
    version                          = optional(string)
    override_existing                = optional(bool, false)
    remove_addon_resources_on_delete = optional(bool, true)
    configurations                   = optional(map(string), {})
  }))
  default = {}
}

variable "freeform_tags" {
  type    = map(string)
  default = {}
}

variable "defined_tags" {
  type    = map(string)
  default = {}
}
