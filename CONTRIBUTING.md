# Contributing

Thanks for considering a contribution.

## Before opening a pull request

- Explain the problem and the proposed change.
- Keep the reusable module independent of any one tenancy, region, VCN, or environment.
- Add or update variable descriptions, validation, outputs, and examples as appropriate.
- Do not commit state files, credentials, private keys, real `.tfvars` files, or `.terraform/`.
- Run `terraform fmt -recursive`.
- Run `terraform init -backend=false` and `terraform validate` in both the module root and `examples/dev`.
- Include relevant plan output or test notes when the change affects resource behavior.

## Compatibility

Changes should remain compatible with the Terraform and OCI provider version constraints documented in `versions.tf`, unless the pull request explicitly proposes a version policy change.
