data "aws_ssoadmin_instances" "current" {}

locals {
  manage_identity_center       = var.identity_center_user_name != null
  identity_center_instance_arn = one(data.aws_ssoadmin_instances.current.arns)
  identity_store_id            = one(data.aws_ssoadmin_instances.current.identity_store_ids)
}

data "aws_identitystore_user" "bootstrap_admin" {
  count = local.manage_identity_center ? 1 : 0

  identity_store_id = local.identity_store_id

  alternate_identifier {
    unique_attribute {
      attribute_path  = "UserName"
      attribute_value = var.identity_center_user_name
    }
  }
}

resource "aws_identitystore_group" "administrators" {
  count = local.manage_identity_center ? 1 : 0

  identity_store_id = local.identity_store_id
  display_name      = "AccountAdministrators"
  description       = "Administrators for this AWS account"
}

resource "aws_identitystore_group_membership" "bootstrap_admin" {
  count = local.manage_identity_center ? 1 : 0

  identity_store_id = local.identity_store_id
  group_id          = aws_identitystore_group.administrators[0].group_id
  member_id         = data.aws_identitystore_user.bootstrap_admin[0].user_id
}

resource "aws_ssoadmin_permission_set" "administrator" {
  count = local.manage_identity_center ? 1 : 0

  instance_arn     = local.identity_center_instance_arn
  name             = "AccountAdministrator"
  description      = "Bootstrap administrator access; replace with narrower daily-use permission sets for a team"
  session_duration = "PT4H"
}

resource "aws_ssoadmin_managed_policy_attachment" "administrator" {
  count = local.manage_identity_center ? 1 : 0

  instance_arn       = local.identity_center_instance_arn
  permission_set_arn = aws_ssoadmin_permission_set.administrator[0].arn
  managed_policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/AdministratorAccess"
}

resource "aws_ssoadmin_account_assignment" "administrators" {
  count = local.manage_identity_center ? 1 : 0

  instance_arn       = local.identity_center_instance_arn
  permission_set_arn = aws_ssoadmin_permission_set.administrator[0].arn

  principal_id   = aws_identitystore_group.administrators[0].group_id
  principal_type = "GROUP"

  target_id   = data.aws_caller_identity.current.account_id
  target_type = "AWS_ACCOUNT"

  depends_on = [aws_ssoadmin_managed_policy_attachment.administrator]
}
