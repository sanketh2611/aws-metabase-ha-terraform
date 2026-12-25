data "aws_caller_identity" "current" {}

ephemeral "random_password" "encryption_key" {
  length  = 32
  special = false
}

ephemeral "random_password" "session_key" {
  length  = 32
  special = false
}

resource "aws_secretsmanager_secret" "app" {
  name_prefix = "${var.name}-app-"

  recovery_window_in_days = 7
}

resource "aws_secretsmanager_secret_version" "app" {
  secret_id = aws_secretsmanager_secret.app.id

  secret_string_wo = jsonencode({
    encryption_key = base64encode(ephemeral.random_password.encryption_key.result)
    session_key    = base64encode(ephemeral.random_password.session_key.result)
  })

  secret_string_wo_version = 1
}

resource "aws_iam_role" "ec2" {
  name = "${var.name}-ec2-role"

  permissions_boundary = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:policy/metabase-ec2-permissions-boundary"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [{
      Effect = "Allow"

      Principal = {
        Service = "ec2.amazonaws.com"
      }

      Action = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.ec2.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_role_policy" "app" {
  name = "${var.name}-app-policy"
  role = aws_iam_role.ec2.id

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect = "Allow"

        Action = [
          "secretsmanager:GetSecretValue"
        ]

        Resource = [
          var.db_secret_arn,
          aws_secretsmanager_secret.app.arn
        ]
      },
      {
        Effect = "Allow"

        Action = [
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]

        Resource = [
          "arn:aws:logs:${var.region}:${data.aws_caller_identity.current.account_id}:log-group:/metabase/${var.name}:log-stream:*"
        ]
      }
    ]
  })
}

resource "aws_iam_instance_profile" "ec2" {
  name = "${var.name}-instance-profile"
  role = aws_iam_role.ec2.name
}