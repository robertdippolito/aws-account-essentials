variable "aws_region" {
  description = "Home Region for regional resources and the multi-Region trail."
  type        = string
  default     = "us-east-1"
}

variable "name_prefix" {
  description = "Lowercase prefix used in resource names."
  type        = string
  default     = "account-guardrails"

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]{1,30}[a-z0-9]$", var.name_prefix))
    error_message = "name_prefix must be 3-32 lowercase letters, numbers, or hyphens, and cannot start or end with a hyphen."
  }
}

variable "alert_email" {
  description = "Address that receives budget and cost anomaly notifications."
  type        = string
  sensitive   = true

  validation {
    condition     = can(regex("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", var.alert_email))
    error_message = "alert_email must look like a valid email address."
  }
}

variable "monthly_budget_usd" {
  description = "Monthly cost budget in US dollars."
  type        = number
  default     = 25

  validation {
    condition     = var.monthly_budget_usd > 0
    error_message = "monthly_budget_usd must be greater than zero."
  }
}

variable "anomaly_threshold_usd" {
  description = "Minimum total dollar impact before an anomaly is included in the daily email."
  type        = number
  default     = 10

  validation {
    condition     = var.anomaly_threshold_usd > 0
    error_message = "anomaly_threshold_usd must be greater than zero."
  }
}

variable "identity_center_user_name" {
  description = "UserName of the bootstrap user already created in IAM Identity Center, or null to skip Identity Center resources."
  type        = string
  default     = null
  nullable    = true

  validation {
    condition     = var.identity_center_user_name == null ? true : length(trimspace(var.identity_center_user_name)) > 0
    error_message = "identity_center_user_name must be null or a non-empty username."
  }
}

variable "cloudtrail_retention_days" {
  description = "Number of days to retain CloudTrail objects in S3."
  type        = number
  default     = 365

  validation {
    condition     = var.cloudtrail_retention_days >= 90
    error_message = "cloudtrail_retention_days must be at least 90."
  }
}
