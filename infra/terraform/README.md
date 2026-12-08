# AgroFactura Cloud - Infraestructura como Código (Terraform / GCP)

Módulo raíz de Terraform para aprovisionar la infraestructura Cloud de **AgroFactura Cloud** sobre **Google Cloud Platform (GCP)** con estado remoto en **HCP Terraform**.

---

## Arquitectura de Módulos

```text
infra/terraform/
├── .tflint.hcl                   # Reglas de análisis estático TFLint
├── backend.tf                    # Configuración de estado remoto y lock en HCP Terraform
├── providers.tf                  # Proveedor google (~> 6.0) y default_labels
├── variables.tf                  # Variables tipadas y validaciones de entrada
├── main.tf                       # Orquestación de capas: red, persistencia y cómputo
├── outputs.tf                    # Salidas operativas y comandos de túnel IAP
├── terraform.tfvars.example      # Plantilla de variables sin credenciales reales
└── modules/
    ├── network/                  # VPC aislada, subred pública/privada, Cloud NAT y firewall
    ├── persistence/              # Disco persistente pd-standard y política diaria de snapshots
    └── compute/                  # Shielded VM sin IP pública, SA mínimo privilegio y Docker Compose
```

---

## Variables Principales

| Nombre | Descripción | Valor por Defecto |
| :--- | :--- | :--- |
| `gcp_project_id` | ID del proyecto en Google Cloud Platform | *(Obligatoria)* |
| `gcp_region` | Región GCP (`us-central1` apta para *Always Free*) | `"us-central1"` |
| `gcp_zone` | Zona de disponibilidad | `"us-central1-a"` |
| `environment` | Entorno (`dev`, `staging`, `prod`) | `"dev"` |
| `allowed_app_cidrs` | Rangos CIDR autorizados en puerto `8000` | `["192.0.2.1/32"]` |
| `machine_type` | Tipo de máquina GCE | `"e2-micro"` |
| `data_disk_size_gb` | Tamaño del disco persistente PostgreSQL (GB) | `15` |

---

## Salidas (*Outputs*) Principales

| Output | Descripción |
| :--- | :--- |
| `vpc_id` | ID de la VPC creada |
| `public_subnet_id` / `private_subnet_id` | IDs de las subredes pública y privada |
| `app_firewall_name` / `ssh_firewall_name` | Nombres de las reglas de firewall mínimo privilegio |
| `persistent_disk_name` | Nombre del disco de datos persistente |
| `vm_instance_name` / `vm_private_ip` | Nombre e IP interna de la instancia GCE |
| `iap_ssh_command` | Comando para acceder por SSH vía Cloud IAP |
| `iap_ui_tunnel_command` | Comando para abrir túnel seguro al puerto `8000` |

---

## Flujo de Operación Rápida

```bash
# 1. Validación offline (sintaxis, formato, TFLint y seguridad Trivy)
cd infra/terraform
terraform fmt -check -recursive
terraform init -backend=false
terraform validate
tflint --init && tflint --recursive
trivy config --severity MEDIUM,HIGH,CRITICAL --exit-code 1 .

# 2. Preparar credenciales locales y variables privadas
terraform login
gcloud auth application-default login
cp terraform.tfvars.example terraform.tfvars

# 3. Aprovisionamiento real en GCP con estado remoto en HCP Terraform
terraform init
terraform plan
terraform apply

# 4. Acceso seguro a la aplicación (túnel Zero-Trust vía Cloud IAP)
$(terraform output -raw iap_ui_tunnel_command)
# Abrir http://localhost:8000 en el navegador

# 5. Experimento Reconciler Pattern (tras inducir drift manual en GCP Console)
terraform plan   # Observación del desvío
terraform apply  # Reconciliación al estado deseado

# 6. Apagado y liberación completa de recursos
terraform destroy
```

Consulta la memoria completa y el protocolo paso a paso en [`docs/hito3.md`](../../docs/hito3.md).
