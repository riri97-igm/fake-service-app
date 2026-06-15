# fake-service-app

A Terraform project that provisions a **multi-VPC AWS network topology** simulating an isolated microservice architecture for a retail banking application. Three independent VPCs — each representing a dedicated service boundary — are connected via VPC Peering, Application Load Balancers, and Route 53 Private Hosted Zone for clean internal DNS routing.

---

## Architecture Overview

```
Internet
    │
    ▼
retail-banking.hellocloudbank.com  (Route 53 Private Hosted Zone)
    │
    ▼
┌─────────────────────────────────────────────────────┐
│  customer-profile-vpc  (10.0.0.0/16)                │
│                                                     │
│  ┌─────────────────────────────────────────────┐   │
│  │ customer-alb (internet-facing) :80           │   │──── Internet Gateway
│  └─────────────────────────────────────────────┘   │
│  ┌─────────────────────────────────────────────┐   │
│  │ Public Subnet  10.0.1.0/24  (ap-southeast-1a)│  │
│  │  [EC2] customer-profile-svc :8081            │   │
│  └─────────────────────────────────────────────┘   │
│  ┌─────────────────────────────────────────────┐   │
│  │ Public Subnet  10.0.3.0/24  (ap-southeast-1c)│  │
│  │  (ALB secondary AZ)                          │   │
│  └─────────────────────────────────────────────┘   │
└──────────────────────┬──────────────────────────────┘
                       │ VPC Peering (customer-account-peer)
                       │ account.hellocloudbank.com
                       ▼
┌─────────────────────────────────────────────────────┐
│  account-vpc  (192.168.0.0/16)                      │
│                                                     │
│  ┌─────────────────────────────────────────────┐   │
│  │ Public Subnet  192.168.1.0/24               │   │──── IGW + NAT Gateway
│  └─────────────────────────────────────────────┘   │
│  ┌─────────────────────────────────────────────┐   │
│  │ Private Subnet  192.168.2.0/24 (1a)         │   │
│  │  [EC2] account-svc :8082                    │   │
│  │  [ALB] account-alb (internal) :8082         │   │
│  └─────────────────────────────────────────────┘   │
│  ┌─────────────────────────────────────────────┐   │
│  │ Private Subnet  192.168.3.0/24 (1b)         │   │
│  │  (ALB secondary AZ)                          │   │
│  └─────────────────────────────────────────────┘   │
└──────────────────────┬──────────────────────────────┘
                       │ VPC Peering (account-statement-peer)
                       │ statement.hellocloudbank.com
                       ▼
┌─────────────────────────────────────────────────────┐
│  statement-vpc  (172.16.0.0/16)                     │
│                                                     │
│  ┌─────────────────────────────────────────────┐   │
│  │ Public Subnet  172.16.1.0/24               │    │──── IGW + NAT Gateway
│  └─────────────────────────────────────────────┘   │
│  ┌─────────────────────────────────────────────┐   │
│  │ Private Subnet  172.16.2.0/24 (1a)          │   │
│  │  [EC2] statement-svc :8083                  │   │
│  │  [ALB] statement-alb (internal) :8083       │   │
│  └─────────────────────────────────────────────┘   │
│  ┌─────────────────────────────────────────────┐   │
│  │ Private Subnet  172.16.3.0/24 (1b)          │   │
│  │  (ALB secondary AZ)                          │   │
│  └─────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────┘
```

Traffic flows **linearly**: `Internet → customer-alb → customer-profile-svc → account-alb → account-svc → statement-alb → statement-svc`

There is **no direct peering** between `customer-profile-vpc` and `statement-vpc`.

---

## Request Trace — Step by Step

| Step | From | To | DNS | Port |
|------|------|----|-----|------|
| 1 | Internet | customer-alb | `retail-banking.hellocloudbank.com` | :80 |
| 2 | customer-alb | customer-profile-svc | — | :8081 |
| 3 | customer-profile-svc | account-alb | `account.hellocloudbank.com` | :8082 |
| 4 | account-alb | account-svc | — | :8082 |
| 5 | account-svc | statement-alb | `statement.hellocloudbank.com` | :8083 |
| 6 | statement-alb | statement-svc | — | :8083 |

---

## VPC Summary

| VPC | CIDR | Public Subnet | Private Subnet | Extra Subnet (ALB) | NAT Gateway |
|-----|------|---------------|----------------|--------------------|-------------|
| customer-profile-vpc | `10.0.0.0/16` | `10.0.1.0/24` (1a) | `10.0.2.0/24` | `10.0.3.0/24` (1c) | ✗ |
| account-vpc | `192.168.0.0/16` | `192.168.1.0/24` (1a) | `192.168.2.0/24` (1a) | `192.168.3.0/24` (1b) | ✓ |
| statement-vpc | `172.16.0.0/16` | `172.16.1.0/24` (1a) | `172.16.2.0/24` (1a) | `172.16.3.0/24` (1b) | ✓ |

---

## Application Load Balancers

| ALB | Type | VPC | Port | DNS |
|-----|------|-----|------|-----|
| `customer-alb` | Internet-facing | customer-profile-vpc | :80 | `retail-banking.hellocloudbank.com` |
| `account-alb` | Internal | account-vpc | :8082 | `account.hellocloudbank.com` |
| `statement-alb` | Internal | statement-vpc | :8083 | `statement.hellocloudbank.com` |

Health check config for all ALBs: interval `15s`, threshold `2`, timeout `5s`, matcher `200`.

---

## Route 53 Private Hosted Zone

Domain: `hellocloudbank.com` — private, only resolvable inside the 3 VPCs.

| Record | Type | Target |
|--------|------|--------|
| `retail-banking.hellocloudbank.com` | A (alias) | customer-alb |
| `account.hellocloudbank.com` | A (alias) | account-alb |
| `statement.hellocloudbank.com` | A (alias) | statement-alb |

> For local browser testing, add the ALB IP to `/etc/hosts`:
> ```bash
> echo "$(dig +short <customer-alb-dns> | head -1) retail-banking.hellocloudbank.com" | sudo tee -a /etc/hosts
> ```

---

## Services

| Service | Script | Port | Subnet | Upstream |
|---------|--------|------|--------|----------|
| `customer-profile-svc` | `customer-profile.sh` | 8081 | public | `http://account.hellocloudbank.com` |
| `account-svc` | `account.sh` | 8082 | private | `http://statement.hellocloudbank.com` |
| `statement-svc` | `statement.sh` | 8083 | private | none (leaf) |

All services run as **systemd units** using [nicholasjackson/fake-service](https://github.com/nicholasjackson/fake-service) v0.26.2 on Ubuntu 24.04.

---

## Security Group Rules

### customer-sg (customer-profile-vpc)

| Direction | Port | Protocol | Source |
|-----------|------|----------|--------|
| Ingress | 22 | TCP | Admin IP (`/32`) |
| Ingress | 8081 | TCP | `0.0.0.0/0` |
| Ingress | 8082 | TCP | `192.168.0.0/16` (account-vpc response) |
| Egress | All | All | `0.0.0.0/0` |

### account-sg (account-vpc)

| Direction | Port | Protocol | Source |
|-----------|------|----------|--------|
| Ingress | 8082 | TCP | `10.0.0.0/16` + `192.168.0.0/16` (customer-vpc + account ALB) |
| Ingress | 22 | TCP | `10.0.0.0/16` (customer-vpc) |
| Ingress | 8083 | TCP | `172.16.0.0/16` (statement-vpc response) |
| Egress | All | All | `0.0.0.0/0` |

### statement-sg (statement-vpc)

| Direction | Port | Protocol | Source |
|-----------|------|----------|--------|
| Ingress | 8083 | TCP | `192.168.0.0/16` + `172.16.0.0/16` (account-vpc + statement ALB) |
| Ingress | 22 | TCP | `192.168.0.0/16` (account-vpc) |
| Egress | All | All | `0.0.0.0/0` |

---

## VPC Peering Connections

| Connection | Requester | Accepter | Purpose |
|------------|-----------|----------|---------|
| `customer-account-peer` | customer-profile-vpc | account-vpc | customer → account service calls |
| `account-statement-peer` | account-vpc | statement-vpc | account → statement service calls |

---

## Route Table Design

### customer-profile-vpc — public route table
| Destination | Target |
|-------------|--------|
| `0.0.0.0/0` | Internet Gateway |
| `192.168.0.0/16` | customer-account-peer |

### account-vpc — public route table
| Destination | Target |
|-------------|--------|
| `0.0.0.0/0` | Internet Gateway |
| `10.0.0.0/16` | customer-account-peer |

### account-vpc — private route table
| Destination | Target |
|-------------|--------|
| `0.0.0.0/0` | NAT Gateway |
| `10.0.0.0/16` | customer-account-peer |
| `172.16.0.0/16` | account-statement-peer |

### statement-vpc — private route table
| Destination | Target |
|-------------|--------|
| `0.0.0.0/0` | NAT Gateway |
| `192.168.0.0/16` | account-statement-peer |

---

## Prerequisites

- [Terraform](https://developer.hashicorp.com/terraform/downloads) >= 1.14
- AWS CLI configured with `master-programmatic-admin` profile
- IAM permissions for VPC, EC2, ELB, and Route 53

Verify your profile:
```bash
aws sts get-caller-identity --profile master-programmatic-admin
```

---

## Usage

```bash
# 1. Clone the repository
git clone https://github.com/riri97-igm/fake-service-app.git
cd fake-service-app

# 2. Initialize Terraform
terraform init

# 3. Review the plan
terraform plan

# 4. Apply the infrastructure
terraform apply -auto-approve

# 5. Get outputs
terraform output

# 6. Test
curl http://$(terraform output -raw customer_alb_dns)/ | jq .

# 7. Destroy when done
terraform destroy -auto-approve
```

---

## Failover Test

The ALB health checks automatically detect unhealthy targets and stop routing traffic.

```bash
# 1. Stop account EC2 to simulate failure
aws ec2 stop-instances \
  --instance-ids <account_app_instance_id> \
  --profile master-programmatic-admin \
  --region ap-southeast-1

# 2. Watch live — upstream call to account-svc will fail after ~30s
watch -n 3 'curl -s http://retail-banking.hellocloudbank.com/ | jq ".code, .upstream_calls"'

# 3. Check ALB target health
aws elbv2 describe-target-health \
  --target-group-arn <account-tg-arn> \
  --profile master-programmatic-admin \
  --region ap-southeast-1 \
  | jq '.TargetHealthDescriptions[0].TargetHealth'

# 4. Recover — start instance back
aws ec2 start-instances \
  --instance-ids <account_app_instance_id> \
  --profile master-programmatic-admin \
  --region ap-southeast-1
```

Failover timeline: health check interval `15s` × threshold `2` = **~30s** to detect failure and recovery.

---

## Input Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `customer_vpc_cidr` | `10.0.0.0/16` | CIDR for customer-profile-vpc |
| `account_vpc_cidr` | `192.168.0.0/16` | CIDR for account-vpc |
| `statement_vpc_cidr` | `172.16.0.0/16` | CIDR for statement-vpc |
| `instance_type` | `t3.micro` | EC2 instance type |

---

## Project Structure

```
fake-service-app/
├── versions.tf          # Provider config (region: ap-southeast-1, profile: master-programmatic-admin)
├── variables.tf         # CIDR blocks and instance type
├── data.tf              # Ubuntu 24.04 AMI lookup
├── vpc.tf               # VPCs, subnets, IGWs, NAT gateways, security groups, peering, route tables
├── alb.tf               # 3 ALBs, target groups, listeners, ALB security groups, extra subnets
├── instance.tf          # EC2 instances for all 3 services
├── key-pair.tf          # RSA key pair + local .pem file
├── route53.tf           # Private hosted zone + DNS alias records
├── output.tf            # Output values
├── customer-profile.sh  # user_data: installs and starts customer-profile-svc
├── account.sh           # user_data: installs and starts account-svc
├── statement.sh         # user_data: installs and starts statement-svc
└── README.md
```

---

## Cost Estimate

| Resource | Cost |
|----------|------|
| 3 × EC2 t3.micro | ~$0.038/hr |
| 2 × NAT Gateway | ~$0.09/hr |
| 3 × ALB | ~$0.024/hr |
| Route 53 hosted zone | ~$0.50/mo |

> Always run `terraform destroy -auto-approve` when done testing to avoid unnecessary charges.

---

## Design Decisions

**Three isolated VPCs** — each service lives in its own VPC to enforce hard network boundaries. A compromised service cannot reach others beyond what the peering and security group rules explicitly allow.

**Linear peering topology** — customer peers with account; account peers with statement. Statement has no direct route to customer, mirroring a real microservice call chain and preventing unintended lateral access.

**3 Application Load Balancers** — one internet-facing for customer entry point, two internal for service-to-service communication. ALBs provide health checks, automatic failover, and stable DNS names.

**Route 53 Private Hosted Zone** — clean internal DNS names (`account.hellocloudbank.com`, `statement.hellocloudbank.com`) instead of AWS-generated ALB hostnames. Private — only resolvable inside the 3 VPCs.

**NAT Gateways on account and statement** — private subnets need outbound internet access to pull packages without being directly reachable from the internet.

**Port-scoped security groups** — each service binds to a dedicated port (8081, 8082, 8083) and ingress rules only allow traffic from the specific upstream VPC CIDR.

**systemd services** — fake-service runs as a systemd unit on each EC2, ensuring automatic restart on failure (`Restart=always`).

---

## Author

**riri97-igm** — [github.com/riri97-igm](https://github.com/riri97-igm)
