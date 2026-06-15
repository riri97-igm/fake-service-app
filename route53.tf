###################################################
# ROUTE 53 PRIVATE HOSTED ZONE
###################################################

resource "aws_route53_zone" "private" {
  name = "hellocloudbank.com"

  vpc {
    vpc_id = aws_vpc.customer.id
  }

  tags = {
    Name = "hellocloudbank-private-zone"
  }
}

# Associate account and statement VPCs to the hosted zone
resource "aws_route53_zone_association" "account" {
  zone_id = aws_route53_zone.private.zone_id
  vpc_id  = aws_vpc.account.id
}

resource "aws_route53_zone_association" "statement" {
  zone_id = aws_route53_zone.private.zone_id
  vpc_id  = aws_vpc.statement.id
}

###################################################
# DNS RECORDS
###################################################

resource "aws_route53_record" "customer" {
  zone_id = aws_route53_zone.private.zone_id
  name    = "retail-banking.hellocloudbank.com"
  type    = "A"

  alias {
    name                   = aws_lb.customer.dns_name
    zone_id                = aws_lb.customer.zone_id
    evaluate_target_health = true
  }
}

resource "aws_route53_record" "account" {
  zone_id = aws_route53_zone.private.zone_id
  name    = "account.hellocloudbank.com"
  type    = "A"

  alias {
    name                   = aws_lb.account.dns_name
    zone_id                = aws_lb.account.zone_id
    evaluate_target_health = true
  }
}

resource "aws_route53_record" "statement" {
  zone_id = aws_route53_zone.private.zone_id
  name    = "statement.hellocloudbank.com"
  type    = "A"

  alias {
    name                   = aws_lb.statement.dns_name
    zone_id                = aws_lb.statement.zone_id
    evaluate_target_health = true
  }
}