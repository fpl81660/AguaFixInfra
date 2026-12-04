resource "aws_ssm_parameter" "runtime" {
  name             = "/aguafix/production/runtime"
  type             = "SecureString"
  value_wo_version = var.secret_version
  value_wo = jsonencode({
    DB_PASSWORD                = var.db_password
    MAILER_USER                = var.mailer_user
    MAILER_TOKEN               = var.mailer_token
    REPORTS_NOTIFICATION_EMAIL = var.reports_notification_email
    SESSION_SECRET             = var.session_secret
    MUNICIPAL_USER_IDS         = join(",", var.municipal_user_ids)
    NOIP_USERNAME              = var.noip_username
    NOIP_PASSWORD              = var.noip_password
  })
}

resource "aws_iam_role" "ec2" {
  name = "aguafix-ec2"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy" "ec2" {
  name = "aguafix-runtime"
  role = aws_iam_role.ec2.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = "ssm:GetParameter"
        Resource = aws_ssm_parameter.runtime.arn
      },
      {
        Effect   = "Allow"
        Action   = ["s3:PutObject", "s3:GetObject", "s3:DeleteObject"]
        Resource = "${aws_s3_bucket.photos.arn}/reports/*"
      },
    ]
  })
}

resource "aws_iam_instance_profile" "ec2" {
  name = "aguafix-ec2"
  role = aws_iam_role.ec2.name
}

resource "aws_iam_openid_connect_provider" "github" {
  count          = var.github_oidc_provider_arn == null ? 1 : 0
  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]
}

resource "aws_iam_role" "github_deploy" {
  name = "aguafix-github-deploy"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Federated = var.github_oidc_provider_arn != null ? var.github_oidc_provider_arn : aws_iam_openid_connect_provider.github[0].arn
      }
      Action = "sts:AssumeRoleWithWebIdentity"
      Condition = {
        StringEquals = {
          "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
          "token.actions.githubusercontent.com:sub" = "repo:${var.github_repository}:ref:refs/heads/main"
        }
      }
    }]
  })
}

resource "aws_iam_role_policy" "github_deploy" {
  name = "aguafix-ssh"
  role = aws_iam_role.github_deploy.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = "ec2:DescribeInstanceConnectEndpoints"
        Resource = "*"
        Condition = {
          StringEquals = { "ec2:Region" = var.aws_region }
        }
      },
      {
        Effect   = "Allow"
        Action   = "ec2-instance-connect:OpenTunnel"
        Resource = aws_ec2_instance_connect_endpoint.aguafix.arn
        Condition = {
          NumericEquals = { "ec2-instance-connect:remotePort" = 22 }
          IpAddress     = { "ec2-instance-connect:privateIpAddress" = "${aws_instance.api.private_ip}/32" }
        }
      }
    ]
  })
}
