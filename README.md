# Terraform Stacks Demo — multi-environment on a single AWS account

A minimal, end-to-end [Terraform Stacks](https://developer.hashicorp.com/terraform/language/stacks)
demo for HCP Terraform: **one stack, two components, two deployments**
(`dev` and `prod`) in a **single AWS account**, isolated by region and CIDR.

Every resource is free-tier (VPC, subnet, security group, empty S3 bucket),
so you can leave it running at **$0**.

```
                Stack configuration (this repo)
        ┌───────────────────────────────────────────────┐
        │   component "network"   ──▶   component "app" │
        │   VPC + public subnet         SG + S3 bucket  │
        └───────────────────────────────────────────────┘
                 │                              │
      ┌──────────┴──────────┐        ┌──────────┴──────────┐
      │ deployment "dev"    │        │ deployment "prod"   │
      │ ap-southeast-1      │        │ us-east-1           │
      │ 10.10.0.0/16        │        │ 10.20.0.0/16        │
      │ auto-approved       │        │ manual approval     │
      └─────────────────────┘        └─────────────────────┘
                 └──────── same AWS account ────────┘
```

## Why Stacks? (what this repo demonstrates)

| Feature | Where to look |
|---|---|
| Component graph — `app` consumes `component.network.vpc_id` directly, no `terraform_remote_state` | `components.tfcomponent.hcl` |
| One configuration, N environments — each `deployment` block stamps out the whole graph with its own inputs | `deployments.tfdeploy.hcl` |
| Per-deployment provider configuration — region and credentials come from deployment inputs | `providers.tfcomponent.hcl` |
| Keyless OIDC auth — a short-lived JWT per run, exchanged for AWS credentials; no static keys | `identity_token` block + `bootstrap/` |
| Orchestration rules — `dev` and no-op plans apply automatically, `prod` changes wait for a human | `deployment_auto_approve` blocks |

The modules under `modules/` are **plain Terraform modules** — Stacks
orchestrates ordinary `.tf` code; only the stack layer uses the
`.tfcomponent.hcl` / `.tfdeploy.hcl` languages.

## Repository layout

```
├── components.tfcomponent.hcl   # component graph: network ──▶ app
├── providers.tfcomponent.hcl    # AWS provider, configured per deployment
├── variables.tfcomponent.hcl    # stack-level inputs (region, CIDR, role, token)
├── outputs.tfcomponent.hcl      # stack-level outputs, shown per deployment in the UI
├── deployments.tfdeploy.hcl     # dev + prod deployments, OIDC token, approval rules
├── .terraform-version           # Terraform version pin (required by Stacks)
├── modules/
│   ├── network/                 # VPC + public subnet
│   └── app/                     # security group + S3 bucket
└── bootstrap/                   # one-time OIDC provider + IAM role (run locally)
```

## Prerequisites

- Terraform **v1.13+** (`terraform stacks` subcommands; this repo pins the
  version in `.terraform-version`)
- An **HCP Terraform** account and organization with Stacks available
- An **AWS account** and admin-ish local credentials (only for the one-time
  bootstrap — the stack itself never uses your local credentials)

## Setup

### 0. Create the stack and point the config at your org

In HCP Terraform, create a project and an (empty, non-VCS) stack inside it.
Then adjust the names to yours in two places:

- `bootstrap/main.tf` — the `tfc_organization`, `tfc_project`, `tfc_stack`
  variable defaults (or pass `-var` flags instead)
- the `terraform stacks configuration upload` command in step 3

Authenticate the CLI once with `terraform login`.

### 1. Bootstrap the AWS OIDC trust (one-time)

With your own AWS credentials active locally:

```sh
cd bootstrap
terraform init
terraform apply
terraform output role_arn
```

This creates an OIDC identity provider for `app.terraform.io` and an IAM
role whose trust policy only accepts tokens from **your specific stack**.
The role carries `PowerUserAccess` for demo convenience — scope it down to
VPC/EC2/S3 actions if you want to showcase least privilege.

### 2. Wire in the role ARN

Paste the `role_arn` output into `locals.role_arn` in
`deployments.tfdeploy.hcl`, replacing the `ACCOUNT_ID` placeholder.

### 3. Upload the configuration

From the repo root:

```sh
terraform stacks init
terraform stacks providers-lock
terraform stacks validate
terraform stacks configuration upload \
  -organization-name <your-org> \
  -project-name <your-project> \
  -stack-name <your-stack>
```

### 4. Watch it roll out

Open the stack in HCP Terraform (**Projects → your project → Stacks**):

- `dev` plans and **applies automatically** (`deployment_auto_approve` rule)
- `prod` plans, then **waits for approval** in the UI

Each deployment gets its own state, plan history, and outputs.

## Iterating

Edit anything, re-run `terraform stacks configuration upload` — every upload
creates a new configuration version and re-plans all deployments. Add
`-speculative` to plan without the option to apply.

Ideas to explore from here:

- Add a `staging` deployment block (~8 lines) and watch a third environment appear
- Change `vpc_cidr` for one deployment only — see divergence handled cleanly
- Add a third component that consumes `component.app` outputs
- Publish a stack output and consume it from a second stack (linked stacks)

## Teardown

For each deployment in the UI: **Deployment → Destruction and deletion →
Create destroy plan**, approve it, then delete the stack. Finally remove
the bootstrap IAM resources:

```sh
cd bootstrap
terraform destroy
```

## Costs

VPCs, subnets, security groups, and empty S3 buckets are free. Nothing in
this demo launches compute, NAT gateways, or EIPs.
