# Production-style AWS setup for the same FlashCart chart:
# a VPC across 2 availability zones, an EKS cluster in private subnets,
# and ECR repositories for the 3 images.
#
# CI runs fmt + validate only. Running `terraform apply` creates real AWS
# resources that cost money (EKS control plane + EC2 nodes + NAT gateway).

data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  azs = slice(data.aws_availability_zones.available.names, 0, 2)
}

module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 5.0"

  name = "${var.cluster_name}-vpc"
  cidr = "10.0.0.0/16"

  azs             = local.azs
  private_subnets = ["10.0.1.0/24", "10.0.2.0/24"]
  public_subnets  = ["10.0.101.0/24", "10.0.102.0/24"]

  enable_nat_gateway   = true
  single_nat_gateway   = true # one NAT gateway keeps the demo cheaper
  enable_dns_hostnames = true

  # Tags that let Kubernetes place load balancers in the right subnets
  public_subnet_tags  = { "kubernetes.io/role/elb" = 1 }
  private_subnet_tags = { "kubernetes.io/role/internal-elb" = 1 }
}

module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "~> 20.0"

  cluster_name    = var.cluster_name
  cluster_version = var.kubernetes_version

  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnets # worker nodes have no public IPs

  cluster_endpoint_public_access           = true
  enable_cluster_creator_admin_permissions = true

  eks_managed_node_groups = {
    default = {
      instance_types = var.node_instance_types
      min_size       = 1
      max_size       = 4
      desired_size   = var.node_count
    }
  }
}

resource "aws_ecr_repository" "images" {
  for_each = toset(["flashcart-api", "flashcart-web", "flashcart-pipeline"])

  name                 = each.key
  image_tag_mutability = "IMMUTABLE" # a tag always points to the same image

  image_scanning_configuration {
    scan_on_push = true # AWS scans every pushed image for vulnerabilities
  }

  encryption_configuration {
    encryption_type = "AES256"
  }
}
