output "aws_account_id" {
  description = "AWS account configured by this stack."
  value       = data.aws_caller_identity.current.account_id
}

output "budget_name" {
  description = "Monthly budget name."
  value       = aws_budgets_budget.monthly.name
}

output "identity_center_permission_set_arn" {
  description = "Administrator permission set created for the bootstrap group."
  value       = try(aws_ssoadmin_permission_set.administrator[0].arn, null)
}

output "cloudtrail_arn" {
  description = "ARN of the multi-Region trail."
  value       = aws_cloudtrail.account.arn
}

output "cloudtrail_bucket" {
  description = "Private S3 bucket receiving CloudTrail logs."
  value       = aws_s3_bucket.cloudtrail.id
}
