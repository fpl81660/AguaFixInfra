output "public_ip" {
  value = aws_instance.api.public_ip
}

output "api_url" {
  value = "http://${local.hostname}/"
}

output "api_https_url" {
  value = "https://${local.hostname}/"
}

output "ssh_command" {
  value = "ssh -i /ruta/a/clave-privada -o 'ProxyCommand=aws ec2-instance-connect open-tunnel --region ${var.aws_region} --instance-connect-endpoint-id ${aws_ec2_instance_connect_endpoint.aguafix.id} --private-ip-address ${aws_instance.api.private_ip} --remote-port 22' ubuntu@${local.hostname}"
}

output "github_variables" {
  value = {
    AWS_REGION          = var.aws_region
    AWS_DEPLOY_ROLE_ARN = aws_iam_role.github_deploy.arn
    EC2_ENDPOINT_ID     = aws_ec2_instance_connect_endpoint.aguafix.id
    EC2_PRIVATE_IP      = aws_instance.api.private_ip
  }
}

output "bucket_name" {
  value = aws_s3_bucket.photos.id
}

output "instance_id" {
  value = aws_instance.api.id
}
