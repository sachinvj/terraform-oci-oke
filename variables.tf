
/*
oci iam availability-domain list --compartment-id <COMPARTMENT_OCID> \
 --region us-chicago-1 --output table
 
oci compute image list \
  --region ap-melbourne-1
  --compartment-id <TENANCY_OCID> \
  --operating-system "Oracle Linux" \
  --operating-system-version "9" \
  --shape "VM.Standard.E5.Flex" \
  --all \
  --query 'data[].{Name:"display-name",ID:id}' \
  --output table

 oci ce node-pool-options get \
  --node-pool-option-id all \
  --region ap-melbourne-1 \
  --query 'data.sources[].{Name:"source-name",ImageOCID:"image-id",Type:"source-type"}' \
  --output table

*/

variable "region" {
  description = "OCI region where the OKE cluster and node pool will be created."
  type        = string
  default     = "ap-melbourne-1"
}

variable "compartment_id" {
  description = "OCID of the compartment where the OKE cluster and node pool will be created."
  type        = string
}

variable "cluster_name" {
  description = "Name of the OKE cluster."
  type        = string
  validation {
    condition     = length(trimspace(var.cluster_name)) > 0
    error_message = "cluster_name must not be empty."
  }
}

variable "vcn_id" {
  description = "OCID of the existing VCN."
  type        = string
}

variable "kubernetes_version" {
  description = "Kubernetes version supported by OKE in the selected region."
  type        = string
}

variable "control_plane_subnet_id" {
  description = "OCID of the subnet for the Kubernetes API endpoint."
  type        = string
}

variable "control_plane_is_public" {
  description = "Whether the Kubernetes API endpoint receives a public IP. Prefer false for private clusters."
  type        = bool
  default     = false
}

variable "control_plane_nsg_ids" {
  description = "Optional NSG OCIDs attached to the Kubernetes API endpoint."
  type        = list(string)
  default     = []
}


variable "service_lb_subnet_ids" {
  description = "Subnet OCIDs used by OCI service load balancers."
  type        = list(string)
  default     = []
}

variable "pods_cidr" {
  description = "Pod CIDR for the cluster. Must not overlap with VCN, peered, service, or on-premises networks."
  type        = string
  default     = "10.244.0.0/16"
}

variable "services_cidr" {
  description = "Kubernetes service CIDR. Must not overlap with pod, VCN, peered, or on-premises networks."
  type        = string
  default     = "10.96.0.0/16"
}

variable "cluster_type" {
  description = "OKE cluster type, such as BASIC_CLUSTER or ENHANCED_CLUSTER."
  type        = string
  default     = "ENHANCED_CLUSTER"
  validation {
    condition     = contains(["BASIC_CLUSTER", "ENHANCED_CLUSTER"], var.cluster_type)
    error_message = "cluster_type must be BASIC_CLUSTER or ENHANCED_CLUSTER."
  }
}

variable "cni_type" {
  description = "OKE pod networking type. OCI_VCN_IP_NATIVE requires pod_subnet_ids."
  type        = string
  default     = "OCI_VCN_IP_NATIVE"
  validation {
    condition     = contains(["OCI_VCN_IP_NATIVE", "FLANNEL_OVERLAY"], var.cni_type)
    error_message = "cni_type must be OCI_VCN_IP_NATIVE or FLANNEL_OVERLAY."
  }
}

variable "pod_subnet_ids" {
  description = "Subnet OCIDs for VCN-native pod networking."
  type        = list(string)
  default     = []
  validation {
    condition     = var.cni_type != "OCI_VCN_IP_NATIVE" || length(var.pod_subnet_ids) > 0
    error_message = "At least one pod subnet OCID is required when cni_type is OCI_VCN_IP_NATIVE."
  }
}

variable "pod_nsg_ids" {
  description = "Optional NSG OCIDs associated with VCN-native pods."
  type        = list(string)
  default     = []
}

variable "node_nsg_ids" {
  description = "Optional NSG OCIDs attached to worker node VNICs."
  type        = list(string)
  default     = []
}

variable "max_pods_per_node" {
  description = "Maximum pods per worker node for VCN-native networking; must fit the selected shape's VNIC limits."
  type        = number
  default     = 31
  validation {
    condition     = var.max_pods_per_node >= 1 && floor(var.max_pods_per_node) == var.max_pods_per_node
    error_message = "max_pods_per_node must be a positive whole number."
  }
}

variable "node_pool_name" {
  description = "Name of the managed worker node pool."
  type        = string
}

variable "node_pool_size" {
  description = "Desired number of worker nodes."
  type        = number
  default     = 2
  validation {
    condition     = var.node_pool_size >= 1 && floor(var.node_pool_size) == var.node_pool_size
    error_message = "node_pool_size must be a positive whole number."
  }
}

variable "node_shape" {
  description = "OCI compute shape for worker nodes, for example VM.Standard.E5.Flex."
  type        = string
}

variable "node_shape_config" {
  description = "Shape configuration for flexible shapes; set to null for fixed shapes."
  type = object({
    ocpus         = number
    memory_in_gbs = number
  })
  default = null
  validation {
    condition = var.node_shape_config == null ? true : (
      var.node_shape_config.ocpus > 0 && var.node_shape_config.memory_in_gbs > 0
    )
    error_message = "node_shape_config ocpus and memory_in_gbs must be positive."
  }
}

variable "node_image_id" {
  description = "OCID of an OKE-compatible worker image for the selected region, Kubernetes version, and shape."
  type        = string
}

variable "ssh_public_key" {
  description = "SSH public key installed on worker nodes. This is a public key, not a private key."
  type        = string
  validation {
    condition     = length(trimspace(var.ssh_public_key)) > 0
    error_message = "ssh_public_key must contain an SSH public key."
  }
}

variable "node_placements" {
  description = "Placement entries; provide one entry for each availability domain used by the node pool."
  type = list(object({
    availability_domain = string
    subnet_id           = string
  }))
  validation {
    condition     = length(var.node_placements) > 0
    error_message = "Provide at least one node placement."
  }
}

variable "initial_node_labels" {
  description = "Kubernetes labels applied to nodes when they join the cluster."
  type        = map(string)
  default     = {}
}

variable "cluster_addons" {
  description = "Optional OKE-managed add-ons keyed by OCI add-on name, for example CertManager or KubernetesMetricsServer."
  type = map(object({
    version                          = optional(string)
    override_existing                = optional(bool, false)
    remove_addon_resources_on_delete = optional(bool, true)
    configurations                   = optional(map(string), {})
  }))
  default = {}
}

variable "freeform_tags" {
  description = "Freeform tags applied to OKE resources."
  type        = map(string)
  default     = {}
}

variable "defined_tags" {
  description = "Defined tags applied to OKE resources. Keys must use Namespace.TagName format."
  type        = map(string)
  default     = {}
}
