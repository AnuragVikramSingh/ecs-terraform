# ECS Terraform - Secure API Container Deployment

Terraform configuration for deploying a secure, configurable API container on AWS ECS with Fargate.

## Architecture Overview

This module deploys the following infrastructure:

- **VPC** with public and private subnets across multiple Availability Zones
- **Application Load Balancer (ALB)** in public subnets for traffic routing
- **ECS Cluster** with Fargate launch type running in private subnets
- **NAT Gateway** for private subnet internet access (ECR pulls, external APIs)
- **Auto Scaling** based on CPU and memory utilization
- **CloudWatch** logging with configurable retention and metric alarms
- **AWS Secrets Manager** for secure secret injection into containers
- **IAM Roles** with least-privilege policies
- **VPC Flow Logs** for network traffic monitoring

```
Internet
    |
   ALB (public subnets)
    |
ECS Service (private subnets, Fargate)
    |
NAT Gateway --> Internet (for ECR pulls, external calls)
```

## Module Structure

The Terraform configuration is organized into reusable child modules:

```
.
├── main.tf                  # Provider config and module composition
├── variables.tf             # Root input variables
├── outputs.tf               # Root outputs (referencing module outputs)
├── terraform.tfvars.example # Example variable values
├── README.md
└── modules/
    ├── networking/          # VPC, subnets, IGW, NAT, route tables, flow logs
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    ├── security/            # ALB and ECS security groups with rules
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    ├── alb/                 # Application Load Balancer, target group, listener
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    ├── ecs/                 # ECS cluster, task definition, service, IAM, secrets, log group
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    └── monitoring/          # CloudWatch metric alarms, auto-scaling policies
        ├── main.tf
        ├── variables.tf
        └── outputs.tf
```

### Module Dependency Order

1. **networking** - No dependencies
2. **security** - Depends on networking (vpc_id)
3. **alb** - Depends on networking (subnets) and security (ALB security group)
4. **ecs** - Depends on networking (private subnets), security (ECS security group), and alb (target group, listener)
5. **monitoring** - Depends on ecs (cluster/service names) and alb (ARN suffixes for alarms)

## Prerequisites

- [Terraform](https://www.terraform.io/downloads) >= 1.5
- AWS CLI configured with appropriate credentials
- An ECR repository with your container image (or any accessible container registry)
- AWS account with permissions to create VPC, ECS, ALB, IAM, and CloudWatch resources

## Usage

1. Clone this repository:

```bash
git clone <repository-url>
cd ecs-terraform
```

2. Create your variables file:

```bash
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your values
```

3. Initialize Terraform:

```bash
terraform init
```

4. Review the execution plan:

```bash
terraform plan
```

5. Apply the configuration:

```bash
terraform apply
```

6. After deployment, access your API via the ALB DNS name:

```bash
terraform output alb_dns_name
```

## Input Variables

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| `project_name` | Name of the project, used for resource naming | `string` | - | Yes |
| `environment` | Deployment environment (dev, staging, prod) | `string` | - | Yes |
| `aws_region` | AWS region for resource deployment | `string` | `us-east-1` | No |
| `vpc_cidr` | CIDR block for the VPC | `string` | `10.0.0.0/16` | No |
| `public_subnet_cidrs` | CIDR blocks for public subnets | `list(string)` | `["10.0.1.0/24", "10.0.2.0/24"]` | No |
| `private_subnet_cidrs` | CIDR blocks for private subnets | `list(string)` | `["10.0.10.0/24", "10.0.11.0/24"]` | No |
| `availability_zones` | Availability zones for subnet placement | `list(string)` | `["us-east-1a", "us-east-1b"]` | No |
| `container_image` | Docker image URI for the API container | `string` | - | Yes |
| `container_port` | Port the container listens on | `number` | `8080` | No |
| `container_cpu` | CPU units for the container (1 vCPU = 1024) | `number` | `256` | No |
| `container_memory` | Memory in MiB for the container | `number` | `512` | No |
| `desired_count` | Desired number of ECS tasks | `number` | `2` | No |
| `min_capacity` | Minimum number of ECS tasks for auto-scaling | `number` | `1` | No |
| `max_capacity` | Maximum number of ECS tasks for auto-scaling | `number` | `10` | No |
| `health_check_path` | Path for ALB health check | `string` | `/health` | No |
| `enable_container_insights` | Enable CloudWatch Container Insights | `bool` | `true` | No |
| `log_retention_days` | Number of days to retain CloudWatch logs | `number` | `30` | No |
| `secrets` | Map of secret names to Secrets Manager ARNs | `map(string)` | `{}` | No |
| `alarm_sns_topic_arn` | SNS topic ARN for CloudWatch alarm notifications | `string` | `""` | No |
| `enable_deletion_protection` | Enable ALB deletion protection (defaults to true for prod) | `bool` | `null` | No |
| `tags` | Additional tags to apply to all resources | `map(string)` | `{}` | No |

## Outputs

| Name | Description |
|------|-------------|
| `alb_dns_name` | DNS name of the Application Load Balancer |
| `alb_arn` | ARN of the Application Load Balancer |
| `ecs_cluster_name` | Name of the ECS cluster |
| `ecs_service_name` | Name of the ECS service |
| `vpc_id` | ID of the VPC |
| `private_subnet_ids` | IDs of the private subnets |
| `public_subnet_ids` | IDs of the public subnets |
| `task_definition_arn` | ARN of the ECS task definition |
| `alb_security_group_id` | ID of the ALB security group |
| `ecs_security_group_id` | ID of the ECS tasks security group |

## Security Features

- **Private subnets for ECS tasks**: Containers are not directly accessible from the internet
- **Least-privilege IAM roles**: Task execution role scoped to ECR, logs, and specific secrets; task role has minimal permissions
- **Security groups**: ALB accepts only HTTP/HTTPS; ECS tasks accept traffic only from the ALB on the container port
- **Secrets via AWS Secrets Manager**: No plaintext secrets in task definitions; secrets are injected at runtime
- **VPC Flow Logs**: All network traffic is logged for auditing
- **Deployment circuit breaker**: Automatic rollback on failed deployments
- **NAT Gateway**: Private subnets use NAT for controlled outbound access

## Customization

### Adding HTTPS Support

To enable HTTPS, add an ACM certificate and update the ALB listener:

```hcl
resource "aws_lb_listener" "https" {
  load_balancer_arn = aws_lb.main.arn
  port              = 443
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-TLS13-1-2-2021-06"
  certificate_arn   = "arn:aws:acm:region:account:certificate/cert-id"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.main.arn
  }
}
```

### Adding Application Secrets

Add secrets to AWS Secrets Manager and reference them:

```hcl
secrets = {
  "DATABASE_URL" = "arn:aws:secretsmanager:us-east-1:123456789012:secret:my-secret-id"
}
```

### Multi-AZ NAT Gateways

For production, consider deploying one NAT Gateway per AZ for higher availability.

## Destroying Infrastructure

```bash
terraform destroy
```

Note: The Secrets Manager secret has `prevent_destroy` enabled. To destroy it, first remove the lifecycle block from `secrets.tf`.
