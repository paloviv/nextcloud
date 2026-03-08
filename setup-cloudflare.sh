# Cloudflare Tunnel Setup Script
# This script installs and configures Cloudflare Tunnel (cloudflared) for exposing your Nextcloud

#!/bin/bash

set -e

log_info() {
    echo "[INFO] $1"
}

log_error() {
    echo "[ERROR] $1"
}

# Check if running as root
if [[ $EUID -ne 0 ]]; then
   log_error "This script must be run as root (use sudo)"
   exit 1
fi

log_info "Installing Cloudflare Tunnel (cloudflared)..."

# Add Cloudflare repo
curl -L https://pkg.cloudflare.com/cloudflare-main.gpg | apt-key add -
echo 'deb http://pkg.cloudflare.com/ focal main' | tee /etc/apt/sources.list.d/cloudflare-main.list

# Install cloudflared
apt-get update
apt-get install -y cloudflare-warp cloudflared

log_info "Cloudflared installed successfully"
log_info ""
log_info "Next steps:"
log_info "1. Create a tunnel: cloudflared tunnel create nextcloud"
log_info "2. Create config file at ~/.cloudflared/config.yml (see cloudflare-tunnel-config.yml template)"
log_info "3. Route DNS: cloudflared tunnel route dns nextcloud nextcloud.yourdomain.com"
log_info "4. Install as service: cloudflared service install"
log_info "5. Start service: systemctl start cloudflared"
log_info ""
log_info "To check tunnel status: cloudflared tunnel list"
log_info "To check tunnel logs: journalctl -u cloudflared -f"
