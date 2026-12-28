module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "21.31.0"

  name               = var.cluster_name
  kubernetes_version = var.kubernetes_version

  endpoint_public_access                   = true
  endpoint_private_access                  = true
  enable_cluster_creator_admin_permissions = true

  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnets

  # Reglas específicas de Security Group para el tier de nodos/aplicación
  node_security_group_additional_rules = {
    ingress_http_from_vpc = {
      description = "Permitir trafico HTTP hacia pods desde la VPC / Load Balancer"
      protocol    = "tcp"
      from_port   = 80
      to_port     = 80
      type        = "ingress"
      cidr_blocks = [module.vpc.vpc_cidr_block]
    }
  }
addons = {
    vpc-cni = {
      before_compute = true
      most_recent    = true
    }
    kube-proxy = {
      before_compute = true
      most_recent    = true
    }
    coredns = {
      most_recent = true
    }
  }
  eks_managed_node_groups = {
    general = {
      name           = "acme-nodes"
      instance_types = var.node_instance_types
      capacity_type  = var.node_capacity_type

      min_size     = 2
      max_size     = 3
      desired_size = 2
    }
  }
}