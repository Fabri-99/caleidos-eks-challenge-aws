# Reto Técnico Caleidos — Cloud Specialist (Soporte) | AWS EKS HA

Implementación de una arquitectura de alta disponibilidad en **AWS** utilizando **Terraform** y **Amazon EKS**, con escalamiento horizontal automático (**HPA**), balanceo de tráfico entre réplicas y documentación operativa para escenarios de soporte en producción.

## Arquitectura y Estrategia FinOps vs. Producción

El entorno de laboratorio está parametrizado para minimizar el consumo de créditos AWS sin sacrificar la demostración de alta disponibilidad multi-AZ a nivel de cómputo y red:

| Componente | Configuración Lab (FinOps) | Configuración Producción (ACME) |
| :--- | :--- | :--- |
| **Red (VPC)** | 2 AZs, subnets públicas y privadas | 2–3 AZs, subnets públicas, privadas y aisladas |
| **Salida a Internet** | 1 NAT Gateway (`single_nat_gateway = true`) | 1 NAT Gateway por AZ (`single_nat_gateway = false`) |
| **Nodos EKS** | `t3.small` con capacidad `SPOT` (2–3 nodos) | `t3.medium`/`m6i` `ON_DEMAND` (o mixto) |
| **Exposición Web** | Service `LoadBalancer` (HTTP:80) | AWS Load Balancer Controller + ALB HTTPS:443 (ACM) |
| **Estado Terraform** | Local (ignorado en Git) | Backend remoto en S3 + bloqueo DynamoDB / locking nativo |

## Estructura del Repositorio

```text
├── docs/
│   ├── architecture.drawio
│   ├── architecture.png
│   └── evidencias/          # Capturas de balanceo, HPA y stress-ng
├── terraform/               # Infraestructura como Código (VPC, EKS, SGs)
└── k8s/                     # Manifiestos YAML (Namespace, Deployment, Service, HPA)
```

## Prerrequisitos

* AWS CLI (`aws configure` con credenciales activas)
* Terraform `>= 1.5`
* `kubectl`

## Despliegue

### 1. Infraestructura (Terraform)
```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
terraform init
terraform plan
terraform apply
```

### 2. Conexión al cluster y Metrics Server
```bash
aws eks update-kubeconfig --region us-east-1 --name acme-eks-ha
kubectl get nodes
kubectl apply -f [https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml](https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml)
```

### 3. Aplicación y HPA (Kubernetes)
```bash
kubectl apply -f k8s/
kubectl get all -n acme-app
```

## Pruebas de Validación

### Balanceo entre Pods y Nodos
```bash
LB_HOST=$(kubectl get svc nginx-acme-svc -n acme-app -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')
for i in $(seq 1 10); do curl -s "http://${LB_HOST}" | grep -E "Pod:|Nodo"; done
```

### Escalamiento Automático (HPA) con `stress-ng`
Terminal 1:
```bash
kubectl get hpa -n acme-app -w
```
Terminal 2:
```bash
POD_NAME=$(kubectl get pods -n acme-app -l app=nginx-acme -o jsonpath='{.items[0].metadata.name}')
kubectl exec -it -n acme-app "$POD_NAME" -- sh -c "apk add --no-cache stress-ng && stress-ng --cpu 1 --timeout 180s"
```

## Limpieza de Recursos (Obligatoria)

Eliminar primero el `Service` tipo `LoadBalancer` para liberar los recursos creados por Kubernetes antes de destruir la VPC:

```bash
kubectl delete -f k8s/03-service.yaml
cd terraform
terraform destroy
```

## Operación y Soporte en Producción

* **Atención de incidentes:** Detección y registro en sistema de tickets/alertas, clasificación de severidad (SEV1–SEV4), priorización por impacto transaccional, escalamiento técnico y comunicación periódica a stakeholders.
* **Estabilización por capas:** Validación de salud en LB/red/SGs, plano de control/nodos EKS, eventos de Pods/probes y ejecución de `kubectl rollout undo` o escalamiento controlado.
* **Análisis de Causa Raíz (RCA):** Correlación mediante Amazon CloudWatch (Logs/Container Insights), eventos de Kubernetes (`kubectl describe` / `kubectl logs --previous`) y métricas del HPA.

## Arquitectura (`us-east-2`)

![Arquitectura EKS HA](docs/arquitectura.png)

## Evidencias del despliegue (`us-east-2`)

### 1. Nodos Multi-AZ y complementos (`vpc-cni`, `kube-proxy`, `coredns`)
![Nodos Multi-AZ](docs/evidencias/01-nodes-multi-az.png)

### 2. Recursos en `acme-app` y métricas de nodos
![Recursos K8s](docs/evidencias/02-k8s-resources.png)

### 3. Balanceo de carga entre nodos y Pods
![Balanceo curl](docs/evidencias/03-load-balancing-curl.png)
![Web NGINX](docs/evidencias/06-nginx-web.png)

### 4. Escalamiento automático (HPA: 2 a 5 réplicas)
![HPA Scale Up](docs/evidencias/04-hpa-scale-up.png)
![Pods escalados](docs/evidencias/05-pods-scaled.png)

### 5. Consola AWS (EKS y VPC)
![EKS Cluster](docs/evidencias/07-aws-eks-cluster.png)
![VPC Red](docs/evidencias/08-aws-vpc-network.png)