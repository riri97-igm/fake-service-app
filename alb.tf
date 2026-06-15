###################################################
# CUSTOMER ALB (internet-facing)
###################################################

resource "aws_lb" "customer" {
  name               = "customer-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.customer_alb.id]
  subnets            = [aws_subnet.customer_public.id, aws_subnet.customer_public_b.id]

  tags = { Name = "customer-alb" }
}

resource "aws_lb_target_group" "customer" {
  name        = "customer-tg"
  port        = 8081
  protocol    = "HTTP"
  vpc_id      = aws_vpc.customer.id
  target_type = "instance"

  health_check {
    path                = "/"
    port                = "8081"
    protocol            = "HTTP"
    healthy_threshold   = 2
    unhealthy_threshold = 2
    interval            = 15
    timeout             = 5
    matcher             = "200"
  }

  tags = { Name = "customer-tg" }
}

resource "aws_lb_target_group_attachment" "customer" {
  count            = 1
  target_group_arn = aws_lb_target_group.customer.arn
  target_id        = aws_instance.customer_app[count.index].id
  port             = 8081
}

resource "aws_lb_listener" "customer" {
  load_balancer_arn = aws_lb.customer.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.customer.arn
  }
}

resource "aws_security_group" "customer_alb" {
  name        = "customer-alb-sg"
  description = "Allow HTTP inbound to customer ALB"
  vpc_id      = aws_vpc.customer.id

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "customer-alb-sg" }
}

resource "aws_subnet" "customer_public_b" {
  vpc_id            = aws_vpc.customer.id
  cidr_block        = "10.0.3.0/24"
  availability_zone = "ap-southeast-1c"

  tags = { Name = "customer-public-subnet-b" }
}

resource "aws_route_table_association" "customer_public_b" {
  subnet_id      = aws_subnet.customer_public_b.id
  route_table_id = aws_route_table.customer_public.id
}

###################################################
# ACCOUNT INTERNAL ALB
###################################################

resource "aws_lb" "account" {
  name               = "account-alb"
  internal           = true
  load_balancer_type = "application"
  security_groups    = [aws_security_group.account_alb.id]
  subnets            = [aws_subnet.account_private.id, aws_subnet.account_private_b.id]

  tags = { Name = "account-alb" }
}

resource "aws_lb_target_group" "account" {
  name        = "account-tg"
  port        = 8082
  protocol    = "HTTP"
  vpc_id      = aws_vpc.account.id
  target_type = "instance"

  health_check {
    path                = "/"
    port                = "8082"
    protocol            = "HTTP"
    healthy_threshold   = 2
    unhealthy_threshold = 2
    interval            = 15
    timeout             = 5
    matcher             = "200"
  }

  tags = { Name = "account-tg" }
}

resource "aws_lb_target_group_attachment" "account" {
  count            = 1
  target_group_arn = aws_lb_target_group.account.arn
  target_id        = aws_instance.account_app[count.index].id
  port             = 8082
}

resource "aws_lb_listener" "account" {
  load_balancer_arn = aws_lb.account.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.account.arn
  }
}

resource "aws_security_group" "account_alb" {
  name        = "account-alb-sg"
  description = "Allow HTTP inbound to account ALB"
  vpc_id      = aws_vpc.account.id

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = [var.customer_vpc_cidr, var.account_vpc_cidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "account-alb-sg" }
}

resource "aws_subnet" "account_private_b" {
  vpc_id            = aws_vpc.account.id
  cidr_block        = "192.168.3.0/24"
  availability_zone = "ap-southeast-1b"

  tags = { Name = "account-private-subnet-b" }
}

resource "aws_route_table_association" "account_private_b" {
  subnet_id      = aws_subnet.account_private_b.id
  route_table_id = aws_route_table.account_private.id
}

###################################################
# STATEMENT INTERNAL ALB
###################################################

resource "aws_lb" "statement" {
  name               = "statement-alb"
  internal           = true
  load_balancer_type = "application"
  security_groups    = [aws_security_group.statement_alb.id]
  subnets            = [aws_subnet.statement_private.id, aws_subnet.statement_private_b.id]

  tags = { Name = "statement-alb" }
}

resource "aws_lb_target_group" "statement" {
  name        = "statement-tg"
  port        = 8083
  protocol    = "HTTP"
  vpc_id      = aws_vpc.statement.id
  target_type = "instance"

  health_check {
    path                = "/"
    port                = "8083"
    protocol            = "HTTP"
    healthy_threshold   = 2
    unhealthy_threshold = 2
    interval            = 15
    timeout             = 5
    matcher             = "200"
  }

  tags = { Name = "statement-tg" }
}

resource "aws_lb_target_group_attachment" "statement" {
  count            = 1
  target_group_arn = aws_lb_target_group.statement.arn
  target_id        = aws_instance.statement_app[count.index].id
  port             = 8083
}

resource "aws_lb_listener" "statement" {
  load_balancer_arn = aws_lb.statement.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.statement.arn
  }
}

resource "aws_security_group" "statement_alb" {
  name        = "statement-alb-sg"
  description = "Allow HTTP inbound to statement ALB"
  vpc_id      = aws_vpc.statement.id

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = [var.account_vpc_cidr, var.statement_vpc_cidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "statement-alb-sg" }
}

resource "aws_subnet" "statement_private_b" {
  vpc_id            = aws_vpc.statement.id
  cidr_block        = "172.16.3.0/24"
  availability_zone = "ap-southeast-1b"

  tags = { Name = "statement-private-subnet-b" }
}

resource "aws_route_table_association" "statement_private_b" {
  subnet_id      = aws_subnet.statement_private_b.id
  route_table_id = aws_route_table.statement_private.id
}