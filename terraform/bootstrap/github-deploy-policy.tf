locals {
  cd_account = data.aws_caller_identity.current.account_id
  cd_region  = "us-east-1"

  cd_environments = ["metabase-dev", "metabase-prod"]

  cd_ec2_roles = [
    for name in local.cd_environments :
    "arn:aws:iam::${local.cd_account}:role/${name}-ec2-role"
  ]

  cd_instance_profiles = [
    for name in local.cd_environments :
    "arn:aws:iam::${local.cd_account}:instance-profile/${name}-*"
  ]

  cd_app_secrets = [
    for name in local.cd_environments :
    "arn:aws:secretsmanager:${local.cd_region}:${local.cd_account}:secret:${name}-app-*"
  ]

  cd_rds_secrets = "arn:aws:secretsmanager:${local.cd_region}:${local.cd_account}:secret:rds!db-*"

  cd_log_streams = [
    for name in local.cd_environments :
    "arn:aws:logs:${local.cd_region}:${local.cd_account}:log-group:/metabase/${name}:log-stream:*"
  ]

  cd_state_keys = [
    "dev/terraform.tfstate",
    "prod/terraform.tfstate"
  ]

  cd_state_objects = [
    for key in local.cd_state_keys :
    "${aws_s3_bucket.tfstate.arn}/${key}"
  ]

  cd_lock_objects = [
    for key in local.cd_state_keys :
    "${aws_s3_bucket.tfstate.arn}/${key}.tflock"
  ]
}


data "aws_iam_policy" "cd_ssm_core" {
  arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

data "aws_iam_policy_document" "cd_ec2_boundary" {
  source_policy_documents = [
    data.aws_iam_policy.cd_ssm_core.policy
  ]

  statement {
    actions = ["secretsmanager:GetSecretValue"]

    resources = concat(
      local.cd_app_secrets,
      [local.cd_rds_secrets]
    )
  }

  statement {
    actions = [
      "logs:CreateLogStream",
      "logs:PutLogEvents"
    ]

    resources = local.cd_log_streams
  }
}

resource "aws_iam_policy" "cd_ec2_boundary" {
  name   = "metabase-ec2-permissions-boundary"
  policy = data.aws_iam_policy_document.cd_ec2_boundary.json
}


resource "aws_iam_role_policy" "github_deploy" {
  name = "metabase-deployment-policy"
  role = aws_iam_role.github_deploy.name

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect   = "Allow"
        Action   = ["s3:ListBucket", "s3:GetBucketLocation"]
        Resource = aws_s3_bucket.tfstate.arn
      },
      {
        Effect = "Allow"
        Action = ["s3:GetObject", "s3:PutObject"]
        Resource = concat(
          local.cd_state_objects,
          local.cd_lock_objects
        )
      },
      {
        Effect   = "Allow"
        Action   = "s3:DeleteObject"
        Resource = local.cd_lock_objects
      },
      {
        Effect = "Allow"
        Action = [
          "ec2:*",
          "autoscaling:*",
          "elasticloadbalancing:*",
          "rds:*",
          "cloudwatch:*",
          "logs:*",
          "sns:*",
          "kms:DescribeKey"
        ]
        Resource = "*"

        Condition = {
          StringEquals = {
            "aws:RequestedRegion" = local.cd_region
          }
        }
      },
      {
        Effect = "Allow"
        Action = [
          "ssm:GetParameter",
          "ssm:GetParameters"
        ]
        Resource = "arn:aws:ssm:us-east-1::parameter/aws/service/ami-amazon-linux-latest/*"
      },
      {
        Effect   = "Allow"
        Action   = "secretsmanager:*"
        Resource = local.cd_app_secrets
      },
      {
        Effect = "Allow"
        Action = [
          "secretsmanager:CreateSecret",
          "secretsmanager:TagResource",
          "secretsmanager:DescribeSecret",
          "secretsmanager:RotateSecret"
        ]
        Resource = local.cd_rds_secrets
      },
      {
        Effect = "Allow"
        Action = [
          "iam:CreateRole",
          "iam:PutRolePermissionsBoundary"
        ]
        Resource = local.cd_ec2_roles

        Condition = {
          ArnEquals = {
            "iam:PermissionsBoundary" = aws_iam_policy.cd_ec2_boundary.arn
          }
        }
      },
      {
        Effect = "Allow"
        Action = [
          "iam:GetRole",
          "iam:DeleteRole",
          "iam:UpdateRole",
          "iam:UpdateAssumeRolePolicy",
          "iam:TagRole",
          "iam:UntagRole",
          "iam:ListRoleTags",
          "iam:PutRolePolicy",
          "iam:GetRolePolicy",
          "iam:DeleteRolePolicy",
          "iam:ListRolePolicies",
          "iam:ListAttachedRolePolicies",
          "iam:ListInstanceProfilesForRole"
        ]
        Resource = local.cd_ec2_roles
      },
      {
        Effect = "Allow"
        Action = [
          "iam:AttachRolePolicy",
          "iam:DetachRolePolicy"
        ]
        Resource = local.cd_ec2_roles

        Condition = {
          ArnEquals = {
            "iam:PolicyARN" = data.aws_iam_policy.cd_ssm_core.arn
          }
        }
      },
      {
        Effect   = "Allow"
        Action   = "iam:PassRole"
        Resource = local.cd_ec2_roles
      },
      {
        Effect = "Allow"
        Action = [
          "iam:CreateInstanceProfile",
          "iam:GetInstanceProfile",
          "iam:DeleteInstanceProfile",
          "iam:AddRoleToInstanceProfile",
          "iam:RemoveRoleFromInstanceProfile",
          "iam:TagInstanceProfile",
          "iam:UntagInstanceProfile",
          "iam:ListInstanceProfileTags"
        ]
        Resource = local.cd_instance_profiles
      },
      {
        Effect = "Allow"
        Action = [
          "iam:GetPolicy",
          "iam:GetPolicyVersion"
        ]
        Resource = [
          data.aws_iam_policy.cd_ssm_core.arn,
          aws_iam_policy.cd_ec2_boundary.arn
        ]
      },
      {
        Effect   = "Allow"
        Action   = "iam:CreateServiceLinkedRole"
        Resource = "arn:aws:iam::${local.cd_account}:role/aws-service-role/*"

        Condition = {
          StringEquals = {
            "iam:AWSServiceName" = [
              "autoscaling.amazonaws.com",
              "elasticloadbalancing.amazonaws.com",
              "rds.amazonaws.com"
            ]
          }
        }
      }
    ]
  })
}