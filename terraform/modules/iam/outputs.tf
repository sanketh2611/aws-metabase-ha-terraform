output "instance_profile_name" {
  value = aws_iam_instance_profile.ec2.name

  depends_on = [
    aws_iam_role_policy.app,
    aws_iam_role_policy_attachment.ssm
  ]
}

output "app_secret_arn" {
  value = aws_secretsmanager_secret.app.arn

  depends_on = [
    aws_secretsmanager_secret_version.app
  ]
}