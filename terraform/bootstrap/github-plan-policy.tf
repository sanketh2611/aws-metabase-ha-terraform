resource "aws_iam_role_policy" "github_plan" {
  name = "metabase-github-plan-policy"
  role = aws_iam_role.github_actions.name

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid    = "AccessStateBucket"
        Effect = "Allow"

        Action = [
          "s3:ListBucket",
          "s3:GetBucketLocation"
        ]

        Resource = aws_s3_bucket.tfstate.arn
      },
      {
        Sid    = "ReadEnvironmentState"
        Effect = "Allow"

        Action = ["s3:GetObject"]

        Resource = [
          "${aws_s3_bucket.tfstate.arn}/dev/terraform.tfstate",
          "${aws_s3_bucket.tfstate.arn}/prod/terraform.tfstate"
        ]
      },
      {
        Sid    = "ManageStateLocks"
        Effect = "Allow"

        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject"
        ]

        Resource = [
          "${aws_s3_bucket.tfstate.arn}/dev/terraform.tfstate.tflock",
          "${aws_s3_bucket.tfstate.arn}/prod/terraform.tfstate.tflock"
        ]
      },
      {
        Sid    = "ReadEC2Information"
        Effect = "Allow"

        Action = [
          "ec2:DescribeAvailabilityZones",
          "ec2:DescribeImages"
        ]

        Resource = "*"
      },
      {
        Sid    = "ReadPublicAMIParameter"
        Effect = "Allow"

        Action = ["ssm:GetParameter"]

        Resource = "arn:aws:ssm:us-east-1::parameter/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
      }
    ]
  })
}

//github_actions_role_arn = "arn:aws:iam::545572979105:role/metabase-github-actions-role"
//state_bucket_name = "metabase-ha-tfstate-545572979105-us-east-1