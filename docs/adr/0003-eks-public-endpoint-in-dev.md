# 3. Public EKS API endpoint in dev only

## Status
Accepted (review by 2027-06-30)

## Context
Trivy (AWS-0040) flags EKS clusters with a public API endpoint as CRITICAL.
A private-only endpoint needs a VPN or an SSM bastion to run kubectl, which adds
cost and setup time to a dev cluster that is created and destroyed every session.

## Decision
- The eks module defaults to `endpoint_public_access = false`.
- Only `envs/dev/eks` enables it, restricted by `public_access_cidrs` to a single /32.
- Every API call still requires IAM authentication through EKS access entries.
- The Trivy check is suppressed inline on that one attribute, with an expiry date.
- The developer's ISP rotates addresses within 139.135.55.0/24, so dev allows that /24 rather than a single /32.

## Consequences
- kubectl works directly from the developer laptop in dev.
- When the developer's IP changes, `terraform.tfvars` must be updated through a PR.
- A prod stack must keep the endpoint private and use a VPN or bastion.
