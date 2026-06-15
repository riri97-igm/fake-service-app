resource "aws_instance" "customer_app" {
  count                       = 1
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = var.instance_type
  key_name                    = aws_key_pair.fake_service_app.key_name
  associate_public_ip_address = true
  subnet_id                   = aws_subnet.customer_public.id
  vpc_security_group_ids      = [aws_security_group.customer.id]
  user_data                   = file("${path.module}/customer-profile.sh")

  tags = { Name = "customer-app-instance-1" }

  depends_on = [aws_route53_record.account]
}

resource "aws_instance" "account_app" {
  count                       = 1
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = var.instance_type
  key_name                    = aws_key_pair.fake_service_app.key_name
  associate_public_ip_address = false
  subnet_id                   = aws_subnet.account_private.id
  vpc_security_group_ids      = [aws_security_group.account.id]
  user_data                   = file("${path.module}/account.sh")

  tags = { Name = "account-app-instance-1" }

  depends_on = [aws_route53_record.statement]
}

resource "aws_instance" "statement_app" {
  count                       = 1
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = var.instance_type
  key_name                    = aws_key_pair.fake_service_app.key_name
  associate_public_ip_address = false
  subnet_id                   = aws_subnet.statement_private.id
  vpc_security_group_ids      = [aws_security_group.statement.id]
  user_data                   = file("${path.module}/statement.sh")

  tags = { Name = "statement-app-instance-1" }
}