# ──────────────────────────────────────────────
# EC2 Instances
# ──────────────────────────────────────────────

output "customer_app_public_ip" {
  description = "Public IP of customer-profile EC2"
  value       = aws_instance.customer_app[0].public_ip
}

output "customer_app_instance_id" {
  description = "Instance ID of customer-profile EC2"
  value       = aws_instance.customer_app[0].id
}

output "account_app_private_ip" {
  description = "Private IP of account-svc EC2"
  value       = aws_instance.account_app[0].private_ip
}

output "account_app_instance_id" {
  description = "Instance ID of account-svc EC2"
  value       = aws_instance.account_app[0].id
}

output "statement_app_private_ip" {
  description = "Private IP of statement-svc EC2"
  value       = aws_instance.statement_app[0].private_ip
}

output "statement_app_instance_id" {
  description = "Instance ID of statement-svc EC2"
  value       = aws_instance.statement_app[0].id
}

# ──────────────────────────────────────────────
# ALB DNS Names
# ──────────────────────────────────────────────

output "customer_alb_dns" {
  description = "Customer ALB DNS — public entry point"
  value       = aws_lb.customer.dns_name
}

output "account_alb_dns" {
  description = "Account internal ALB DNS"
  value       = aws_lb.account.dns_name
}

output "statement_alb_dns" {
  description = "Statement internal ALB DNS"
  value       = aws_lb.statement.dns_name
}

output "customer_service_url" {
  description = "Full URL to test the service"
  value       = "http://${aws_lb.customer.dns_name}"
}

output "ssh_command" {
  description = "SSH into customer-profile EC2"
  value       = "ssh -i fake-service-app.pem ubuntu@${aws_instance.customer_app[0].public_ip}"
}

# ──────────────────────────────────────────────
# VPCs
# ──────────────────────────────────────────────

output "customer_vpc_id" {
  value = aws_vpc.customer.id
}

output "account_vpc_id" {
  value = aws_vpc.account.id
}

output "statement_vpc_id" {
  value = aws_vpc.statement.id
}

# ──────────────────────────────────────────────
# VPC Peering
# ──────────────────────────────────────────────

output "customer_account_peering_id" {
  value = aws_vpc_peering_connection.customer_account.id
}

output "account_statement_peering_id" {
  value = aws_vpc_peering_connection.account_statement.id
}

# ──────────────────────────────────────────────
# Key pair
# ──────────────────────────────────────────────

output "key_pair_name" {
  value = aws_key_pair.fake_service_app.key_name
}