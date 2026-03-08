#!/bin/bash
# Nextcloud IaC Quick Deploy Script
# Interactive script to guide through the entire deployment process

set -e

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Logging functions
log_info() {
    echo -e "${GREEN}[✓]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[!]${NC} $1"
}

log_error() {
    echo -e "${RED}[✗]${NC} $1"
}

log_section() {
    echo ""
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo ""
}

# Check if running as root
if [[ $EUID -ne 0 ]]; then
   log_error "This script must be run as root (use sudo)"
   exit 1
fi

clear

log_section "NEXTCLOUD INFRASTRUCTURE AS CODE - QUICK DEPLOY"

# Check if .env exists
if [ -f ".env" ]; then
    log_warn ".env file already exists. Skipping creation."
else
    log_info "Creating .env from .env.example..."
    if [ ! -f ".env.example" ]; then
        log_error ".env.example not found. Exiting."
        exit 1
    fi
    cp .env.example .env
    log_info ".env created. You'll need to edit it with your values."
fi

log_section "STEP 1: PRE-DEPLOYMENT CHECKS"

# Check if Docker is installed
if command -v docker &> /dev/null; then
    log_info "Docker is installed ($(docker --version))"
else
    log_error "Docker not found. Run setup-host.sh first."
    exit 1
fi

# Check if Docker Compose is installed
if command -v docker-compose &> /dev/null; then
    log_info "Docker Compose is installed ($(docker-compose --version))"
else
    log_error "Docker Compose not found. Run setup-host.sh first."
    exit 1
fi

# Check if docker daemon is running
if docker ps > /dev/null 2>&1; then
    log_info "Docker daemon is running"
else
    log_error "Docker daemon is not running. Start it with: sudo systemctl start docker"
    exit 1
fi

# Source env file
if [ -f ".env" ]; then
    source .env
    log_info ".env file loaded"
else
    log_error ".env file not found"
    exit 1
fi

log_section "STEP 2: VERIFY CONFIGURATION"

echo -e "Current configuration:"
echo -e "  Domain:            ${BLUE}${NEXTCLOUD_DOMAIN}${NC}"
echo -e "  Trusted Domains:   ${BLUE}${NEXTCLOUD_TRUSTED_DOMAINS}${NC}"
echo -e "  Nextcloud Version: ${BLUE}${NEXTCLOUD_VERSION}${NC}"
echo ""

read -p "Is this configuration correct? (yes/no): " -r confirm
if [[ ! $confirm =~ ^[Yy][Ee][Ss]$ ]]; then
    log_error "Please edit .env and run this script again"
    exit 1
fi

log_section "STEP 3: VERIFY DISK MOUNTS"

# Check if mount directories exist
if [ -d "/mnt/sda1" ] && [ -d "/mnt/sdb1" ]; then
    log_info "Mount directories exist"
    
    # Check if mounted
    if mountpoint -q /mnt/sda1; then
        log_info "/mnt/sda1 is mounted"
    else
        log_warn "/mnt/sda1 is NOT mounted. Configure /etc/fstab and run 'mount -a'"
    fi
    
    if mountpoint -q /mnt/sdb1; then
        log_info "/mnt/sdb1 is mounted"
    else
        log_warn "/mnt/sdb1 is NOT mounted. Configure /etc/fstab and run 'mount -a'"
    fi
else
    log_warn "Mount directories not found. They will be created by setup-host.sh"
fi

log_section "STEP 4: DEPLOY NEXTCLOUD"

echo "Your environment is ready. Deploying Nextcloud..."
echo ""

# Pull latest images
log_info "Pulling Docker images..."
docker-compose pull

# Start containers
log_info "Starting containers..."
docker-compose up -d

# Wait for services to be healthy
log_info "Waiting for services to start (this may take 2-5 minutes)..."
sleep 10

# Check container status
log_info "Checking container status..."
docker-compose ps

log_section "STEP 5: VERIFY DEPLOYMENT"

# Wait a bit more for Nextcloud to fully initialize
sleep 5

# Check if Nextcloud is responding
if curl -f http://localhost:8080/status.php > /dev/null 2>&1; then
    log_info "Nextcloud is responding to requests ✓"
else
    log_warn "Nextcloud is not responding yet. It may still be initializing."
    log_warn "Check logs with: docker-compose logs -f app"
fi

log_section "DEPLOYMENT COMPLETE!"

echo ""
echo -e "${GREEN}Your Nextcloud instance is being deployed!${NC}"
echo ""
echo "Next steps:"
echo ""
echo "1. Access Nextcloud at:"
echo -e "   ${BLUE}http://localhost:8080${NC}"
echo -e "   ${BLUE}http://YOUR_SERVER_IP:8080${NC}"
echo ""
echo "2. Wait 5-10 minutes for full initialization"
echo ""
echo "3. Check logs if needed:"
echo -e "   ${YELLOW}docker-compose logs -f app${NC}"
echo ""
echo "4. Setup Cloudflare Tunnel (optional):"
echo -e "   ${YELLOW}sudo bash setup-cloudflare.sh${NC}"
echo ""
echo "5. Setup automated backups:"
echo -e "   ${YELLOW}sudo crontab -e${NC}"
echo -e "   Add: ${YELLOW}0 2 * * * /path/to/nextcloud-backup.sh${NC}"
echo ""
echo "6. Access Portainer for container management:"
echo -e "   ${BLUE}https://YOUR_SERVER_IP:9443${NC}"
echo ""
echo "Documentation: ${BLUE}README.md${NC}"
echo ""
