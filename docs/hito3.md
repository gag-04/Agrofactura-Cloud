# Hito 3: Aprovisionamiento con Infraestructura como Código (IaC) y Verificación del Reconciler Pattern

[![Hito 3](https://img.shields.io/badge/Hito%203-IaC%20%26%20Reconciler-blue?style=flat-square)](./hito3.md)
[![Terraform](https://img.shields.io/badge/Terraform-%3E%3D%201.6-7B42BC?style=flat-square&logo=terraform)](../infra/terraform)
[![Provider: GCP](https://img.shields.io/badge/Cloud-Google%20Cloud%20Platform-4285F4?style=flat-square&logo=googlecloud)](../infra/terraform/providers.tf)
[![Backend: HCP Terraform](https://img.shields.io/badge/Remote%20State-HCP%20Terraform-7B42BC?style=flat-square)](../infra/terraform/backend.tf)
[![Security: Trivy Clean](https://img.shields.io/badge/Trivy%20IaC-0%20Misconfigurations-brightgreen?style=flat-square)](../.github/workflows/ci.yml)

> **Asignatura:** Cloud Computing: Fundamentos e Infraestructuras  
> **Máster Universitario en Ingeniería Informática** — Universidad de Granada  
> **Autor:** Germán Álvarez Gavilán ([@gag-04](https://github.com/gag-04))  
> **Proyecto:** AgroFactura Cloud

---

## Tabla de Contenidos

1. [Objetivo y Arquitectura Cloud-Native](#1-objetivo-y-arquitectura-cloud-native)
2. [Estructura Modular de Terraform (`infra/terraform/`)](#2-estructura-modular-de-terraform-infraterraform)
   - [2.1. Capa de Red (`modules/network`)](#21-capa-de-red-modulesnetwork)
   - [2.2. Capa de Persistencia (`modules/persistence`)](#22-capa-de-persistencia-modulespersistence)
   - [2.3. Capa de Cómputo Endurecida (`modules/compute`)](#23-capa-de-cómputo-endurecida-modulescompute)
3. [Gestión de Estado Remoto y Aislamiento de Secretos](#3-gestión-de-estado-remoto-y-aislamiento-de-secretos)
4. [Validación Estática, Seguridad y Calidad IaC](#4-validación-estática-seguridad-y-calidad-iac)
5. [Guía de Despliegue Real en Google Cloud Platform](#5-guía-de-despliegue-real-en-google-cloud-platform)
6. [Experimento Práctico: Verificación del Patrón Reconciler (Drift)](#6-experimento-práctico-verificación-del-patrón-reconciler-drift)
   - [Fase 1: Estado Deseado (`terraform apply`)](#fase-1-estado-deseado-terraform-apply)
   - [Fase 2: Inducción de Deriva / Drift Manual en GCP Console](#fase-2-inducción-de-deriva--drift-manual-en-gcp-console)
   - [Fase 3: Fase de Observación (`terraform plan`)](#fase-3-fase-de-observación-terraform-plan)
   - [Fase 4: Fase de Reconciliación (`terraform apply`)](#fase-4-fase-de-reconciliación-terraform-apply)
7. [Verificación de Apagado y Control de Costes (Teardown Verification)](#7-verificación-de-apagado-y-control-de-costes-teardown-verification)

---

## 1. Objetivo y Arquitectura Cloud-Native

En el **Hito 3** se aprovisiona la infraestructura completa de **AgroFactura Cloud** sobre **Google Cloud Platform (GCP)** mediante **Terraform** de forma declarativa, modular e idempotente, gestionando el estado remoto y su bloqueo transaccional mediante **HCP Terraform (Terraform Cloud)**.

Siguiendo el principio de **Defensa en Profundidad** y **Cero Confianza (*Zero-Trust*)**, la instancia de cómputo que ejecuta el clúster Docker Compose (`billing-core`, `document-rendering`, `db`) se despliega dentro de una **subred privada sin IP pública directa**, obteniendo conectividad saliente controlada mediante **Cloud NAT** y acceso administrativo/túnel web exclusivamente a través de **Google Cloud Identity-Aware Proxy (IAP)**.

```mermaid
flowchart TB
    Operator["Operador / Agricultor<br>(IP Confiable / Cloud IAP)"]

    subgraph HCP["HCP Terraform (Remote Backend)"]
        State["Estado Remoto + Lock Transaccional"]
    end

    subgraph GCP["Google Cloud Platform (Proyecto AgroFactura)"]
        subgraph VPC["VPC Aislada (agrofactura-dev-vpc)"]
            subgraph PubSub["Subred Pública (10.10.1.0/24)"]
                NATGW["Cloud Router + Cloud NAT"]
            end
            subgraph PrivSub["Subred Privada (10.10.2.0/24)"]
                VM["Compute Engine Shielded VM<br>(e2-micro, Sin IP Pública, OS Login)"]
                Docker["Docker Compose Stack<br>(billing-core :8000 | rendering :8001 | db :5432)"]
                Disk["Disco Persistente (pd-standard)<br>/mnt/agrofactura-data"]
                Snap["Política Snapshots Diarios (7 días)"]
            end
        end
    end

    Operator -- "gcloud start-iap-tunnel (35.235.240.0/20)" --> VM
    VM --> Docker
    Docker <--> Disk
    Disk -. "Backup automático 03:00 UTC" .-> Snap
    VM -- "Egreso seguro (APT / GitHub / Docker)" --> NATGW
    HCP <-->|"terraform plan / apply"| GCP
```

---

## 2. Estructura Modular de Terraform (`infra/terraform/`)

La configuración raíz ([`infra/terraform/`](../infra/terraform/)) sigue la estructura estándar recomendada por HashiCorp:

- [`providers.tf`](../infra/terraform/providers.tf): Restricción de versión de Terraform (`>= 1.6.0`), proveedor `hashicorp/google (~> 6.0)` y etiquetas globales (`default_labels`).
- [`backend.tf`](../infra/terraform/backend.tf): Configuración del bloque `cloud {}` para **HCP Terraform**.
- [`variables.tf`](../infra/terraform/variables.tf): Variables tipadas con bloques `validation` (CIDR, longitudes de proyecto, entornos permitidos).
- [`main.tf`](../infra/terraform/main.tf): Habilitación segura de APIs (`compute.googleapis.com`, `iap.googleapis.com` con `disable_on_destroy = false`) y composición de los 3 módulos.
- [`outputs.tf`](../infra/terraform/outputs.tf): Salidas operativas (IDs de red/subredes, reglas de firewall, disco persistente, IP privada, comandos de túnel IAP).
- [`terraform.tfvars.example`](../infra/terraform/terraform.tfvars.example): Plantilla segura sin secretos ni valores reales.

### 2.1. Capa de Red (`modules/network`)
- **VPC Personalizada (`google_compute_network`):** Desactiva subredes automáticas (`auto_create_subnetworks = false`) con enrutamiento `REGIONAL`.
- **Segmentación de Subredes:**
  - `public-subnet` (`10.10.1.0/24`) con `private_ip_google_access = true` y *VPC Flow Logs* activos.
  - `private-subnet` (`10.10.2.0/24`) con `private_ip_google_access = true` y *VPC Flow Logs* activos.
- **Enrutamiento y Cloud NAT:** Ruta explícita `google_compute_route` y pasarela `google_compute_router` + `google_compute_router_nat` con registro de errores habilitado para dotar de salida controlada a internet a las instancias privadas sin exponerlas.
- **Reglas de Firewall (Mínimo Privilegio + Auditoría):**
  - `allow-iap-tunnel` (prioridad `1000`): Permite TCP `22` y `8000` exclusivamente desde el rango oficial de Google IAP (`35.235.240.0/20`) hacia instancias con etiqueta `agrofactura-iap-ssh`. Nunca abre `0.0.0.0/0`.
  - `allow-app-ingress` (prioridad `1100`): Permite TCP `80`, `443` y `8000` exclusivamente desde la lista `allowed_app_cidrs`.
  - `allow-internal-vpc` (prioridad `1200`): Permite exclusivamente los puertos de servicio (`5432`, `8000`, `8001`) entre las subredes internas de la VPC.
  - Todas las reglas incorporan `log_config { metadata = "INCLUDE_ALL_METADATA" }`.

### 2.2. Capa de Persistencia (`modules/persistence`)
- **Almacenamiento en Bloque (`google_compute_disk`):** Disco `pd-standard` independiente del ciclo de vida del disco de arranque de la VM (15 GB por defecto, dentro del *Always Free Tier* de hasta 30 GB en regiones elegibles).
- **Respaldo Automático (`google_compute_resource_policy`):** Política diaria de *snapshots* a las `03:00` UTC con retención de 7 días y conservación de instantáneas al eliminar el disco origen.

### 2.3. Capa de Cómputo Endurecida (`modules/compute`)
- **Cuenta de Servicio Dedicada (`google_service_account`):** Se evita la cuenta por defecto de Compute Engine. La VM opera con una identidad dedicada limitada estrictamente a `roles/logging.logWriter` y `roles/monitoring.metricWriter` con alcances (`scopes`) restringidos.
- **Endurecimiento de Instancia (*Shielded VM*):**
  - `e2-micro` por defecto (compatible con *GCP Always Free* en `us-central1`).
  - `enable_secure_boot = true`, `enable_vtpm = true`, `enable_integrity_monitoring = true`.
  - `can_ip_forward = false`, `enable-oslogin = "TRUE"`, `block-project-ssh-keys = "TRUE"`, `serial-port-enable = "FALSE"`.
  - **Sin IP pública directa:** Solo interfaz interna en la subred privada.
- **Aprovisionamiento Bootstrap (`startup.sh.tpl`):**
  - Configura un archivo swap de 1 GB para estabilidad de memoria en `e2-micro`.
  - Formatea (solo la primera vez) y monta el disco persistente en `/mnt/agrofactura-data`.
  - Instala Docker Engine y Docker Compose v2.
  - Genera credenciales criptográficas aleatorias localmente en el primer arranque (`openssl rand -hex`) y las guarda en `.env` con permisos `chmod 600` (nunca quedan en texto plano en el estado de Terraform ni en los metadatos de la instancia).
  - Arranca el clúster `docker compose up -d --build` con almacenamiento PostgreSQL redirigido al disco persistente (`/mnt/agrofactura-data/postgres`).

---

## 3. Gestión de Estado Remoto y Aislamiento de Secretos

- **Backend Remoto con Bloqueo:** [`backend.tf`](../infra/terraform/backend.tf) utiliza el bloque `cloud {}` de **HCP Terraform**, garantizando almacenamiento cifrado en la nube del `terraform.tfstate`, historial de versiones y bloqueo distribuido automático frente a ejecuciones simultáneas.
- **Exclusión en Git:** [`.gitignore`](../.gitignore) bloquea de raíz `*.tfstate`, `*.tfstate.*`, `.terraform/`, `*.tfvars`, `*.tfvars.json`, `crash.log`, `override.tf` y ficheros de claves `*-key.json` / `credentials.json`.
- **Archivo de Ejemplo:** [`terraform.tfvars.example`](../infra/terraform/terraform.tfvars.example) documenta todas las variables requeridas con valores ficticios seguros (`192.0.2.1/32`, `203.0.113.10/32` según RFC 5737).

---

## 4. Validación Estática, Seguridad y Calidad IaC

Antes de cualquier despliegue en la nube, toda la infraestructura supera cuatro niveles de verificación automatizada (integrados también en el job `iac-validate` de [`.github/workflows/ci.yml`](../.github/workflows/ci.yml)):

| Herramienta | Propósito | Resultado Verificado |
| :--- | :--- | :--- |
| `terraform fmt -check -recursive` | Formato canónico HCL | **Aprobado (0 diferencias)** |
| `terraform validate` | Validación sintáctica y de grafo de módulos | **Aprobado (`Success! The configuration is valid.`)** |
| `tflint --recursive` | Buenas prácticas de tipado, versiones y variables | **Aprobado (0 advertencias / errores)** |
| `trivy config --severity MEDIUM,HIGH,CRITICAL` | Auditoría de vulnerabilidades CIS/IaC | **Aprobado (0 hallazgos de seguridad)** |

---

## 5. Guía de Despliegue Real en Google Cloud Platform

### Prerrequisitos
1. Disponer de una cuenta en **HCP Terraform** ([app.terraform.io](https://app.terraform.io)) con una organización y el workspace `agrofactura-cloud-hito3` en modo **CLI-driven**.
2. Disponer de un proyecto en **Google Cloud Platform** con facturación vinculada (capa gratuita o créditos de estudiante) y `gcloud` CLI autenticado.

```bash
# 1. Autenticación en HCP Terraform y GCP
terraform login
gcloud auth application-default login

# 2. Preparar variables locales privadas (no versionadas)
cd infra/terraform
cp terraform.tfvars.example terraform.tfvars
# Edita terraform.tfvars con tu gcp_project_id real y tu IP pública (curl -s https://ifconfig.me)

# 3. Indicar tu organización de HCP Terraform (o edita backend.tf)
export TF_CLOUD_ORGANIZATION="<tu-organizacion-hcp>"

# 4. Inicializar estado remoto e inspeccionar plan
terraform init
terraform plan
```

---

## 6. Experimento Práctico: Verificación del Patrón Reconciler (Drift)

El siguiente protocolo empírico demuestra cómo Terraform implementa el bucle de control declarativo (*Desired State* vs *Observed State*):

### Fase 1: Estado Deseado (`terraform apply`)
Ejecutar el despliegue inicial de la infraestructura en GCP:
```bash
cd infra/terraform
terraform apply -auto-approve
```

**Evidencia (Trazas y Captura):**
> *Pendiente de adjuntar tras ejecución con credenciales activas de GCP y HCP Terraform.*
- Traza de consola `terraform apply` (recursos creados: VPC, 2 subredes, Cloud NAT, 3 reglas de firewall, disco persistente, política de snapshots, cuenta de servicio e instancia VM).
- Captura en carpeta `docs/images/hito3/01_desired_state_apply.png` + vista inicial en HCP Terraform / GCP Console.

### Fase 2: Inducción de Deriva / Drift Manual en GCP Console
Desde la **Consola Web de Google Cloud** (*VPC Network > Firewall* o *Compute Engine > VM Instances*), inducir una alteración manual fuera de Terraform sobre un recurso gestionado, por ejemplo:
- **Opción A (Deriva de Seguridad en Red):** En *VPC Network > Firewall*, editar la regla `agrofactura-dev-allow-app-ingress` añadiendo temporalmente el puerto `22` o ampliando el rango origen a `0.0.0.0/0`.
- **Opción B (Deriva de Cómputo):** Detener `agrofactura-dev-app-vm` en *Compute Engine*, cambiar temporalmente su tipo de máquina de `e2-micro` a `e2-small` (o modificar sus etiquetas *labels*) y guardar desde la GUI.

**Evidencia (Captura de la modificación manual en GCP Console):**
- Captura en `docs/images/hito3/02_manual_drift_gcp_console.png`.

### Fase 3: Fase de Observación (`terraform plan`)
Ejecutar `terraform plan` para consultar el estado real en las APIs de GCP y compararlo con el estado deseado declarado en código:
```bash
terraform plan
```

**Evidencia (Salida exacta de detección de drift):**
- Traza mostrando los símbolos de modificación (`~ update in-place`) detectando exactamente el atributo alterado manualmente (rango CIDR / puerto / `machine_type`) y devolviéndolo al valor definido en Terraform.
- Captura en `docs/images/hito3/03_drift_detection_plan.png`.

### Fase 4: Fase de Reconciliación (`terraform apply`)
Ejecutar `terraform apply` para que el motor reconcilie la infraestructura real devolviéndola automáticamente al estado deseado:
```bash
terraform apply
```

**Evidencia (Salida de reconciliación y verificación posterior):**
- Traza de `Apply complete! Resources: 0 added, 1 changed, 0 destroyed.` seguida de un `terraform plan` limpio (`No changes. Your infrastructure matches the configuration.`).
- Captura en `docs/images/hito3/04_reconciliation_apply.png`.

---

## 7. Verificación de Apagado y Control de Costes (Teardown Verification)

Para certificar la eliminación completa de los recursos en Google Cloud Platform y evitar costes recurrentes:

```bash
cd infra/terraform
terraform destroy
```

**Evidencia documental:**
- Salida completa de `Destroy complete! Resources: XX destroyed.`
- Captura de la consola web de GCP / HCP Terraform confirmando que el clúster, la VM, el Cloud NAT y el disco han sido eliminados: `docs/images/hito3/05_teardown_destroy.png`.
