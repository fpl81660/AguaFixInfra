data "aws_ssm_parameter" "ubuntu" {
  name = "/aws/service/canonical/ubuntu/server/24.04/stable/current/amd64/hvm/ebs-gp3/ami-id"
}

resource "aws_key_pair" "api" {
  key_name   = "aguafix-api"
  public_key = var.ssh_public_key
}

locals {
  hostname       = nonsensitive(var.noip_hostname)
  deployment_dir = "/opt/aguafix"
}

resource "aws_instance" "api" {
  ami                         = data.aws_ssm_parameter.ubuntu.value
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.public.id
  associate_public_ip_address = true
  vpc_security_group_ids      = [aws_security_group.api.id]
  key_name                    = aws_key_pair.api.key_name
  iam_instance_profile        = aws_iam_instance_profile.ec2.name

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 2
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = 20
    encrypted   = true
  }

  user_data = templatefile("${path.module}/templates/user_data.sh.tftpl", {
    deployment_dir = local.deployment_dir
    compose        = file("${path.module}/runtime/compose.yaml")
    caddy          = file("${path.module}/runtime/Caddyfile")
    configure      = file("${path.module}/runtime/configure.py")
    noip           = file("${path.module}/runtime/noip.py")
    start          = file("${path.module}/runtime/start.sh")
    settings = jsonencode({
      parameter_name  = aws_ssm_parameter.runtime.name
      region          = var.aws_region
      hostname        = local.hostname
      noip_user_agent = var.noip_user_agent
      docker_user     = var.docker_user
      db_user         = var.db_user
      db_name         = var.db_name
      mailer_service  = var.mailer_service
      bucket_name     = aws_s3_bucket.photos.id
    })
  })

  user_data_replace_on_change = false

  lifecycle {
    ignore_changes = [ami]
  }

  depends_on = [
    aws_iam_role_policy.ec2,
    aws_route_table_association.public,
    aws_vpc_security_group_egress_rule.api,
    aws_s3_bucket_public_access_block.photos,
  ]

  tags = {
    Name = "aguafix-api"
  }
}
