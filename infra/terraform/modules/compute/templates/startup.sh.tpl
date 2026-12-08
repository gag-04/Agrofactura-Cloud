#!/usr/bin/env bash
set -euo pipefail

MOUNT_POINT="/mnt/agrofactura-data"
DEVICE_PATH="/dev/disk/by-id/google-${data_device_name}"
APP_DIR="$${MOUNT_POINT}/app"
PGDATA_DIR="$${MOUNT_POINT}/postgres"

# 1. Configure 1 GB swap file for e2-micro memory stability
if [ ! -f /swapfile ]; then
  fallocate -l 1G /swapfile
  chmod 600 /swapfile
  mkswap /swapfile
  swapon /swapfile
  echo '/swapfile none swap sw 0 0' >> /etc/fstab
fi

# 2. Format (only on first initialization) and mount persistent block disk
mkdir -p "$${MOUNT_POINT}"
if [ -b "$${DEVICE_PATH}" ]; then
  if ! blkid "$${DEVICE_PATH}" >/dev/null 2>&1; then
    mkfs.ext4 -m 0 -E lazy_itable_init=0,lazy_journal_init=0,discard "$${DEVICE_PATH}"
  fi
  if ! mountpoint -q "$${MOUNT_POINT}"; then
    mount -o discard,defaults "$${DEVICE_PATH}" "$${MOUNT_POINT}"
  fi
  if ! grep -q "$${MOUNT_POINT}" /etc/fstab; then
    echo "$${DEVICE_PATH} $${MOUNT_POINT} ext4 discard,defaults,nofail 0 2" >> /etc/fstab
  fi
fi

mkdir -p "$${PGDATA_DIR}"

# 3. Install Docker Engine & Docker Compose plugin if not installed
if ! command -v docker >/dev/null 2>&1; then
  apt-get update -y
  apt-get install -y ca-certificates curl gnupg git openssl
  install -m 0755 -d /etc/apt/keyrings
  curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /etc/apt/keyrings/docker.gpg
  chmod a+r /etc/apt/keyrings/docker.gpg
  . /etc/os-release
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu $${VERSION_CODENAME} stable" > /etc/apt/sources.list.d/docker.list
  apt-get update -y
  apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
  systemctl enable --now docker
fi

# 4. Fetch AgroFactura Cloud repository
if [ ! -d "$${APP_DIR}/.git" ]; then
  git clone --branch "${repository_branch}" "${repository_url}" "$${APP_DIR}"
else
  git -C "$${APP_DIR}" fetch origin
  git -C "$${APP_DIR}" checkout "${repository_branch}"
  git -C "$${APP_DIR}" pull --ff-only origin "${repository_branch}"
fi

# 5. Generate runtime secrets locally on first boot (zero plaintext secrets in Terraform state/metadata)
if [ ! -f "$${APP_DIR}/.env" ]; then
  POSTGRES_PW=$(openssl rand -hex 24)
  JWT_KEY=$(openssl rand -hex 32)
  M2M_KEY=$(openssl rand -hex 32)

  cat > "$${APP_DIR}/.env" <<EOF
PORT_BILLING_CORE=8000
PORT_RENDERING=8001
POSTGRES_USER=agrofactura_user
POSTGRES_PASSWORD=$${POSTGRES_PW}
POSTGRES_DB=agrofactura_db
POSTGRES_PORT=5432
JWT_SECRET=$${JWT_KEY}
JWT_EXPIRATION_HOURS=24
INTERNAL_M2M_TOKEN=$${M2M_KEY}
GDRIVE_MOCK_MODE=true
SMTP_MOCK_MODE=true
EOF
  chmod 600 "$${APP_DIR}/.env"
fi

# 6. Replace PostgreSQL volume with persistent GCP block storage disk
cat > "$${APP_DIR}/compose.override.yaml" <<EOF
services:
  db:
    volumes: !override
      - $${PGDATA_DIR}:/var/lib/postgresql/data
      - ./scripts/init-db.sql:/docker-entrypoint-initdb.d/init.sql:ro
EOF

# 7. Launch AgroFactura Cloud containerized stack
cd "$${APP_DIR}"
docker compose up -d --build
