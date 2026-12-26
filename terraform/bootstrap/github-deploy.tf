resource "aws_iam_role" "github_deploy" {
  name = "metabase-github-deploy-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Federated = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:oidc-provider/token.actions.githubusercontent.com"
      }
      Action = "sts:AssumeRoleWithWebIdentity"
      Condition = {
        StringEquals = {
          "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
        }

        StringLike = {
          "token.actions.githubusercontent.com:sub" = [
            "repo:sanketh2611@217607202/aws-metabase-ha-terraform@1510054481:environment:dev",
            "repo:sanketh2611@217607202/aws-metabase-ha-terraform@1510054481:environment:prod"
          ]
        }
      }
    }]
  })
}

output "github_deploy_role_arn" {
  value = aws_iam_role.github_deploy.arn
}