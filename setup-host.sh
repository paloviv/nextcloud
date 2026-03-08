#!/bin/bash
# Ubuntu 22.04 Host Setup Script for Nextcloud
# This script automates the installation and configuration of Docker, Docker Compose, and Portainer

set -e  # Exit on error

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Logging functions
log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if running as root
if [[ $EUID -ne 0 ]]; then
   log_error "This script must be run as root (use sudo)"
   exit 1
fi

log_info "Starting Ubuntu 22.04 setup for Nextcloud..."

# =============================================================================
# 1. Update system
# =============================================================================
log_info "Step 1: Updating system packages..."
apt-get update
apt-get upgrade -y
apt-get install -y curl wget gnupg2 lsb-release ubuntu-keyring

# =============================================================================
# 2. Install Docker
# =============================================================================
log_info "Step 2: Installing Docker..."
# Add Docker GPG key
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg

# Add Docker repository
echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/ubuntu \
  $(lsb_release -cs) stable" | tee /etc/apt/sources.list.d/docker.list > /dev/null

# Install Docker
apt-get update
apt-get install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin

# Enable and start Docker
systemctl enable docker
systemctl start docker

log_info "Docker installed successfully"

# =============================================================================
# 3. Install Docker Compose (standalone)
# =============================================================================
log_info "Step 3: Installing Docker Compose..."
DOCKER_COMPOSE_VERSION=$(curl -s https://api.github.com/repos/docker/compose/releases/latest | grep -oP '"tag_name": "\K(.*)(?=")')
curl -SL https://github.com/docker/compose/releases/download/${DOCKER_COMPOSE_VERSION}/docker-compose-linux-x86_64 -o /usr/local/bin/docker-compose
chmod +x /usr/local/bin/docker-compose
docker-compose --version

log_info "Docker Compose installed successfully"

# =============================================================================
# 4. Create data directories and mount points
# =============================================================================
log_info "Step 4: Setting up mount points and directories..."

# Create mount points
mkdir -p /mnt/sda1
mkdir -p /mnt/sdb1

# Create Nextcloud data directories
mkdir -p /mnt/sda1/nextcloud/nextcloud
mkdir -p /mnt/sda1/nextcloud/app/custom_apps
mkdir -p /mnt/sda1/nextcloud/app/config
mkdir -p /mnt/sda1/nextcloud/app/data
mkdir -p /mnt/sda1/nextcloud/app/theme
mkdir -p /mnt/sda1/nextcloud/db

# Set appropriate permissions
chmod -R 755 /mnt/sda1/nextcloud

log_info "Directory structure created"

# =============================================================================
# 5. Install Portainer
# =============================================================================
log_info "Step 5: Installing Portainer..."

# Create Portainer volume
docker volume create portainer_data

# Run Portainer container
docker run -d \
  -p 8000:8000 \
  -p 9443:9443 \
  --name portainer \
  --restart=always \
  -v /var/run/docker.sock:/var/run/docker.sock \
  -v portainer_data:/data \
  portainer/portainer-ce:latest

log_info "Portainer installed successfully"
log_info "Access Portainer at: https://localhost:9443"

# =============================================================================
# 6. Setup firewall rules (if ufw is enabled)
# =============================================================================
log_info "Step 6: Configuring firewall..."

# Check if ufw is available
if command -v ufw &> /dev/null; then
    log_info "Opening required ports..."
    ufw allow 22/tcp      # SSH
    ufw allow 80/tcp      # HTTP
    ufw allow 443/tcp     # HTTPS
    ufw allow 8000/tcp    # Portainer
    ufw allow 9443/tcp    # Portainer
    log_info "Firewall rules updated"
else
    log_warn "UFW not found, skipping firewall configuration"
fi

# =============================================================================
# 7. Summary
# =============================================================================
log_info "========================================="
log_info "Setup Completed Successfully!"
log_info "========================================="
log_info ""
log_info "Next steps:"
log_info "1. Configure disk partitions and /etc/fstab for permanent mounts"
log_info "2. Update /mnt/sda1 and /mnt/sdb1 mount points if using different paths"
log_info "3. Set up Cloudflare tunnel (see cloudflare-tunnel-config.yaml)"
log_info "4. Deploy Nextcloud using: docker-compose up -d"
log_info ""
log_info "Important services:"
log_info "- Portainer: https://localhost:9443"
log_info "- Docker and Docker Compose are installed and running"
log_info ""
