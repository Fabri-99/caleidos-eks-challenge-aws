variable "aws_region" {
  description = "Región de AWS donde se desplegará la infraestructura"
  type        = string
  default     = "us-east-1"
}

variable "cluster_name" {
  description = "Nombre del cluster Amazon EKS"
  type        = string
  default     = "acme-eks-ha"
}

variable "environment" {
  description = "Entorno de despliegue (lab, dev, prod)"
  type        = string
  default     = "lab"
}

variable "kubernetes_version" {
  description = "Versión de Kubernetes en soporte estándar de EKS"
  type        = string
  default     = "1.31"
}

variable "single_nat_gateway" {
  description = "true para ahorro en lab (1 NAT); false en producción (1 NAT por AZ)"
  type        = bool
  default     = true
}

variable "node_instance_types" {
  description = "Tipos de instancia EC2 para el node group"
  type        = list(string)
  default     = ["t3.small"]
}

variable "node_capacity_type" {
  description = "SPOT para ahorro en lab; ON_DEMAND para producción"
  type        = string
  default     = "SPOT"
}