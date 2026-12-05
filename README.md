# Terraform OCI OKE Module

A reusable Terraform module for provisioning an Oracle Cloud
Infrastructure (OCI) Kubernetes Engine (OKE) cluster, one managed worker
node pool, and optional OKE-managed add-ons.

The module expects the network infrastructure to exist already. It does
not create VCNs, subnets, route tables, security lists, NSGs, IAM
policies, dynamic groups, or registry resources.

## Features

-   Basic or Enhanced OKE clusters
-   Public or private Kubernetes API endpoint
-   OCI VCN-native or Flannel Overlay pod networking
-   Managed node pool with configurable shape, image, size, and AD
    placement
-   Flexible compute shape configuration
-   Initial Kubernetes node labels
-   Freeform and defined tags
-   Optional OKE-managed add-ons, configured independently
-   Outputs for cluster, API endpoints, node pool, and add-ons

## Requirements

  Requirement              Version
  ------------------------ ----------------------
  Terraform                `>= 1.5.0`
  OCI Terraform provider   `>= 6.0.0, < 10.0.0`

The module does not configure the OCI provider or Terraform backend.
Configure both in the calling root module.

## Usage

``` hcl
module "oke" {
  source = "git::https://github.com/YOUR_ORG/terraform-oci-oke.git?ref=v1.0.0"

  compartment_id          = var.compartment_id
  cluster_name            = "example-oke"
  vcn_id                  = var.vcn_id
  kubernetes_version      = var.kubernetes_version
  control_plane_subnet_id = var.control_plane_subnet_id
  control_plane_is_public = false
  control_plane_nsg_ids   = var.control_plane_nsg_ids

  service_lb_subnet_ids = [var.service_lb_subnet_id]
  cni_type              = "OCI_VCN_IP_NATIVE"
  pod_subnet_ids        = [var.pod_subnet_id]
  pod_nsg_ids           = var.pod_nsg_ids
  node_nsg_ids          = var.node_nsg_ids
  max_pods_per_node     = 31

  node_pool_name = "example-workers"
  node_pool_size = 2
  node_shape     = "VM.Standard.E5.Flex"
  node_shape_config = {
    ocpus         = 2
    memory_in_gbs = 16
  }
  node_image_id  = var.node_image_id
  ssh_public_key = file(pathexpand("~/.ssh/oke.pub"))

  node_placements = [
    {
      availability_domain = var.availability_domain
      subnet_id           = var.worker_subnet_id
    }
  ]

  initial_node_labels = {
    environment = "dev"
    workload    = "general"
  }

  cluster_addons = {
    CertManager = {
      # Omit version to let OCI manage the add-on version.
      remove_addon_resources_on_delete = true
    }

    NativeIngressController = {
      configurations = {
        compartmentId        = var.compartment_id
        loadBalancerSubnetId = var.service_lb_subnet_id
        authType              = "instance"
      }
    }
  }

  freeform_tags = {
    Environment = "dev"
    ManagedBy   = "Terraform"
  }
}
```

For a region with multiple Availability Domains, add one placement
for each AD where you want worker nodes to run. This Chicago example
uses three ADs; use the exact names returned by the OCI CLI.


```
  node_placements = [
    {
      availability_domain = "GjaU:US-CHICAGO-1-AD-1"
      subnet_id           = var.oke_worker_subnet_id
    },
    {
      availability_domain = "GjaU:US-CHICAGO-1-AD-2"
      subnet_id           = var.oke_worker_subnet_id
    },
    {
      availability_domain = "GjaU:US-CHICAGO-1-AD-3"
      subnet_id           = var.oke_worker_subnet_id
    }
  ]
```

See [`examples/dev`](examples/dev) for a complete caller configuration
and example variables file.

## Networking considerations

### Private Kubernetes API endpoint

For a private cluster, set `control_plane_is_public = false` and provide
a subnet suitable for the OKE control-plane endpoint. Ensure that the
administration host can reach the private endpoint and that the required
control-plane, worker, and service traffic is permitted by route tables,
security lists, and NSGs.

### VCN-native pod networking

When `cni_type = "OCI_VCN_IP_NATIVE"`, provide at least one pod subnet
in `pod_subnet_ids`. Pod subnet CIDRs must be planned with the VCN,
peered VCNs, service CIDRs, and on-premises networks in mind.

`max_pods_per_node` must be compatible with the selected worker shape's
VNIC limits and the available subnet address capacity.

### Flannel Overlay

Set `cni_type = "FLANNEL_OVERLAY"` to use overlay networking. Pod subnet
inputs are not used for the node pool in this mode.

### Load balancers

`service_lb_subnet_ids` identifies the subnet(s) OCI should use for
Kubernetes Service load balancers. The subnet must have suitable routing
and security rules for the intended internal or public load-balancer
design.

## Worker images and Kubernetes versions

Supply a worker image OCID compatible with the target region, Kubernetes
version, and compute shape. OKE image availability varies by region and
release. Do not assume an image OCID or Kubernetes version is portable
between regions.

### Discover availability domains

Use the OCI CLI to list the availability domains in the region where you
are deploying the cluster. Replace the compartment OCID and region with
your target values.

``` bash
oci iam availability-domain list \
  --compartment-id <COMPARTMENT_OCID> \
  --region ap-melbourne-1 \
  --output table
```

### Discover OKE-supported node pool images

Use the OKE node pool options command to list the image sources exposed
for the target region. The following example uses `ap-melbourne-1`;
change it to your cluster's region.

``` bash
oci ce node-pool-options get \
  --node-pool-option-id all \
  --region ap-melbourne-1 \
  --query 'data.sources[].{Name:"source-name",ImageOCID:"image-id",Type:"source-type"}' \
  --output table
```

Use an image OCID supported by OKE for the target region, Kubernetes
version, and worker compute shape. Do not assume that an image returned
by the general Compute Images API is supported for OKE worker nodes.

## Add-ons

Add-ons are opt-in and require an Enhanced cluster. The map key is the
OCI add-on name. Each entry supports:

-   `version`: optional version; omit to allow OCI-managed version
    selection.
-   `override_existing`: whether to take over an existing add-on
    installation.
-   `remove_addon_resources_on_delete`: whether Kubernetes resources
    belonging to the add-on should be removed when the Terraform add-on
    resource is deleted.
-   `configurations`: map of add-on configuration key/value strings.

Use the OCI add-on catalog and the configuration schema for the selected
add-on/version to determine valid names and configuration values. Add-on
configuration requirements can change between versions.

## Authentication and provider configuration

Configure the OCI provider in the calling root module using the
authentication method appropriate to your environment (API key, instance
principal, resource principal, or another supported method). Do not
place credentials or private keys in this module.

Example:

``` hcl
terraform {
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
```

## Inputs

  ---------------------------------------------------------------------------------------------
  Name                        Description                        Required Default
  --------------------------- --------------------- --------------------- ---------------------
  `compartment_id`            Compartment OCID                        Yes ---

  `cluster_name`              OKE cluster name                        Yes ---

  `vcn_id`                    Existing VCN OCID                       Yes ---

  `kubernetes_version`        Supported OKE                           Yes ---
                              Kubernetes version                          

  `control_plane_subnet_id`   Control-plane subnet                    Yes ---
                              OCID                                        

  `control_plane_is_public`   Public API endpoint                      No `false`
                              toggle                                      

  `control_plane_nsg_ids`     Control-plane NSG                        No `[]`
                              OCIDs                                       

  `service_lb_subnet_ids`     Service load-balancer                    No `[]`
                              subnet OCIDs                                

  `pods_cidr`                 Cluster pod CIDR                         No `10.244.0.0/16`

  `services_cidr`             Kubernetes service                       No `10.96.0.0/16`
                              CIDR                                        

  `cluster_type`              `BASIC_CLUSTER` or                       No `ENHANCED_CLUSTER`
                              `ENHANCED_CLUSTER`                          

  `cni_type`                  `OCI_VCN_IP_NATIVE`                      No `OCI_VCN_IP_NATIVE`
                              or `FLANNEL_OVERLAY`                        

  `pod_subnet_ids`            VCN-native pod subnet    For VCN-native CNI `[]`
                              OCIDs                                       

  `pod_nsg_ids`               Pod NSG OCIDs                            No `[]`

  `node_nsg_ids`              Worker node VNIC NSG                     No `[]`
                              OCIDs                                       

  `max_pods_per_node`         Maximum pods per                         No `31`
                              worker                                      

  `node_pool_name`            Managed node pool                       Yes ---
                              name                                        

  `node_pool_size`            Desired worker count                     No `2`

  `node_shape`                Worker compute shape                    Yes ---

  `node_shape_config`         OCPU and memory for                      No `null`
                              flexible shapes                             

  `node_image_id`             Compatible worker                       Yes ---
                              image OCID                                  

  `ssh_public_key`            Worker node SSH                         Yes ---
                              public key                                  

  `node_placements`           AD and worker subnet                    Yes ---
                              placement list                              

  `initial_node_labels`       Initial Kubernetes                       No `{}`
                              node labels                                 

  `cluster_addons`            Optional OKE add-ons                     No `{}`
                              map                                         

  `freeform_tags`             Freeform tags                            No `{}`
  
  `defined_tags`              Defined tags                             No `{}`

  ----------------------------------------------------------------------------------------------

## Outputs

The following outputs are exposed by the module:

| Name                | Description                              |
|---------------------|------------------------------------------|
| `cluster_id`        | OKE cluster OCID                         |
| `cluster_name`      | OKE cluster name                         |
| `cluster_endpoints` | Kubernetes API endpoint information      |
| `node_pool_id`      | Managed node pool OCID                   |
| `node_pool_name`    | Managed node pool name                   |
| `addon_ids`         | Map of add-on names to resource IDs      |

## Deploy the example

``` bash
cd examples/dev
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars and provide real values.
terraform init
terraform fmt -recursive
terraform validate
terraform plan
terraform apply
```

The example uses local state by default. For team use, configure a
remote backend in the example's root configuration and keep backend
details out of the reusable module.

## Destroy

``` bash
terraform destroy
```

Review the plan carefully. Destroying the cluster or add-ons can remove
running workloads and Kubernetes resources.

## Contributing

Issues and pull requests are welcome. Before submitting a pull request:

1.  Run `terraform fmt -check -recursive`.
2.  Run `terraform init -backend=false` and `terraform validate` in the
    module root.
3.  Run `terraform init -backend=false` and `terraform validate` in
    `examples/dev`.
4.  Update the README when inputs, outputs, or behavior change.
5.  Never commit Terraform state, credentials, private keys, real
    environment tfvars, or `.terraform/` directories.

## Support

For support, questions, or help using this Terraform OCI OKE module, please contact:

Email: [sacn_sharma@yahoo.com](mailto:sacn_sharma@yahoo.com)

Issues and pull requests are also welcome through the GitHub repository.

## License

MIT