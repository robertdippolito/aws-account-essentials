# AWS Account Essentials with Terraform

This repository installs a practical set of starter guardrails in an AWS account.
It is designed to be usable on its own: no companion video or external walkthrough
is required.

The configuration creates:

- An AWS Budget with a 50% forecasted alert, an 80% actual-spend alert, and a 100% actual-spend alert.
- A service-level Cost Anomaly Detection monitor with a daily email subscription.
- An optional IAM Identity Center administrator group, permission set, policy attachment, and account assignment.
- A multi-Region CloudTrail trail that records management events.
- A private S3 bucket for CloudTrail logs with versioning, encryption, public-access blocking, and lifecycle expiration.

This is a starting point for personal, learning, and lab accounts. Review the plan,
expected AWS charges, retention requirements, and access model before adapting it
for production or a multi-account organization.

## What this does not configure

Some account-bootstrap tasks should remain deliberate, manual actions:

- Root-user MFA, account contact details, and alternate contacts.
- The initial non-root identity used to run Terraform.
- Creation or activation of IAM Identity Center itself.
- Organization-wide controls such as service control policies.
- CloudTrail data events, which can be much higher volume than management events.
- A remote Terraform backend.

Never create root access keys. Run Terraform with a non-root identity and temporary
credentials whenever possible.

## Prerequisites

- Terraform 1.5 or later.
- The AWS CLI, recommended for authentication and verification.
- An AWS account and credentials for a non-root identity allowed to manage the resources in this repository.
- An email address that can receive AWS Budget and Cost Anomaly Detection notifications.
- Optional: an existing IAM Identity Center organization instance and bootstrap user.

The simplest bootstrap path is an administrative identity. For an established
environment, replace broad administrative access with a reviewed least-privilege
deployment role.

## Quick start

Clone the repository and enter its directory:

```bash
git clone https://github.com/robertdippolito/aws-account-essentials.git
cd aws-account-essentials
```

Copy the example inputs:

```bash
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars`. At minimum, replace `you@example.com` with the address that
should receive cost notifications. Choose budget and anomaly thresholds appropriate
for your expected usage.

Authenticate using any standard method supported by the AWS provider. For an AWS CLI
profile, set the profile and verify the destination account before running Terraform:

```bash
export AWS_PROFILE=account-admin
aws sso login --profile "$AWS_PROFILE"
aws sts get-caller-identity
```

If the profile does not use IAM Identity Center, omit the `aws sso login` command.

Initialize Terraform, review a saved plan, and apply exactly that plan:

```bash
terraform init
terraform fmt -check
terraform validate
terraform plan -out=tfplan
terraform apply tfplan
```

Do not approve the plan until `aws sts get-caller-identity` and the Terraform plan
both point to the account you intend to modify.

## Optional IAM Identity Center resources

IAM Identity Center management is disabled by default:

```hcl
identity_center_user_name = null
```

With this value, Terraform installs only the cost and audit guardrails.

To enable the Identity Center resources, first ensure that:

1. The account can access an IAM Identity Center organization instance.
2. The bootstrap user already exists in its identity store.
3. The identity running Terraform can manage Identity Center groups, permission sets, and assignments.
4. You have reviewed current AWS Organizations, account-plan, and pricing implications.

Then set the existing username:

```hcl
identity_center_user_name = "admin-user"
```

Terraform looks up that user, creates an `AccountAdministrators` group, adds the user
to it, creates an `AccountAdministrator` permission set backed by the AWS-managed
`AdministratorAccess` policy, and assigns the group to the current AWS account.

Test the new group-based assignment before removing any temporary bootstrap access.
For routine team access, create narrower permission sets based on least privilege.

## Inputs

| Name | Purpose | Default |
| --- | --- | --- |
| `aws_region` | Home Region for the provider and the multi-Region CloudTrail trail | `us-east-1` |
| `name_prefix` | Lowercase prefix used in resource names | `account-guardrails` |
| `alert_email` | Budget and anomaly notification recipient | Required |
| `monthly_budget_usd` | Monthly budget amount in USD | `25` |
| `anomaly_threshold_usd` | Minimum anomaly impact included in the daily email | `10` |
| `identity_center_user_name` | Existing Identity Center username, or `null` to skip | `null` |
| `cloudtrail_retention_days` | Days to retain current and noncurrent CloudTrail objects | `365` |

Input validation requires a lowercase resource prefix, positive cost thresholds, a
valid-looking email address, and at least 90 days of CloudTrail retention.

## Outputs

After a successful apply, Terraform reports:

- The configured AWS account ID.
- The AWS Budget name.
- The CloudTrail trail ARN.
- The CloudTrail S3 bucket name.
- The optional Identity Center permission-set ARN.

Display them at any time with:

```bash
terraform output
```

## Verify the deployment

After applying:

1. Follow any verification instructions AWS sends to the notification email address.
2. Confirm the budget and anomaly subscription in Billing and Cost Management.
3. Confirm that CloudTrail is logging.
4. Confirm that the log bucket has public access blocked.
5. If enabled, sign in through the Identity Center assignment and test it before removing temporary access.

Useful CLI checks include:

```bash
aws budgets describe-budget \
  --account-id "$(terraform output -raw aws_account_id)" \
  --budget-name "$(terraform output -raw budget_name)"

aws cloudtrail get-trail-status \
  --name "$(terraform output -raw cloudtrail_arn)"

aws s3api get-public-access-block \
  --bucket "$(terraform output -raw cloudtrail_bucket)"
```

Budget and anomaly data are not real time. Notification delivery may also require
email verification or processing time.

## Important behavior and costs

- Budgets and anomaly detection notify; they do not automatically stop resources.
- The trail records management events, not high-volume data events.
- CloudTrail, S3 storage, API usage, and other configured services may incur charges. Review current AWS pricing for your Region and usage.
- The S3 bucket uses `force_destroy = false`, so Terraform cannot silently delete a non-empty audit bucket.
- S3 lifecycle expiration applies to current and noncurrent log-object versions according to `cloudtrail_retention_days`.
- Treat these guardrails as persistent account configuration, not disposable demo infrastructure.

## Terraform state and sensitive data

Terraform state can contain AWS account IDs, ARNs, Identity Center identifiers,
email addresses, and resource names. This repository ignores:

- `terraform.tfvars` and automatic variable files.
- Local state and state backups.
- Saved plan files.
- The `.terraform` provider directory.
- Terraform crash and local override files.

Do not force-add those files. Commit `.terraform.lock.hcl` so collaborators use the
same provider selections.

For shared or production use, configure a secured remote backend with encryption,
access control, locking where supported, and recovery protections. Backend
configuration is intentionally environment-specific and is not included here.

## Removing the resources

These resources protect account access, cost visibility, and audit history. Review a
destroy plan carefully before approving it:

```bash
terraform plan -destroy
```

The CloudTrail bucket intentionally has `force_destroy = false`. A destroy will stop
if that bucket still contains logs or object versions. Decide how long audit data must
be retained and archive or remove it deliberately before attempting to delete the
bucket. Do not work around this safeguard casually.

## Repository layout

```text
.
├── audit.tf                  CloudTrail and protected S3 log storage
├── costs.tf                  Budget and anomaly notifications
├── identity.tf               Optional Identity Center resources
├── outputs.tf                Verification outputs
├── variables.tf              Input definitions and validation
├── versions.tf               Terraform and provider requirements
└── terraform.tfvars.example  Generic example values
```

## Security notes

- No AWS credentials belong in this repository.
- The example variables contain placeholders only.
- Account IDs and resource ARNs are derived from the authenticated AWS identity rather than hardcoded.
- The CloudTrail bucket policy restricts writes to the configured trail ARN and account log prefix.
- The provided administrator permission set is intentionally broad for bootstrap and should not become a default daily-use role for a team.
