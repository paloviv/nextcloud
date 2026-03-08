# Nextcloud Home Lab Setup as Infrastructure as Code

This repository contains a complete Infrastructure as Code (IaC) setup for running Nextcloud on Ubuntu 22.04 with Docker, including Cloudflare Tunnel exposure and automated backups.

## Overview

- **Host OS**: Ubuntu 22.04 LTS
- **Container Runtime**: Docker & Docker Compose
- **Management**: Portainer (optional but recommended)
- **Application**: Nextcloud (latest via Docker)
- **Database**: MariaDB
- **External Access**: Cloudflare Tunnel
- **Backup**: rsync to secondary drive

## Project Structure

```
.
├── setup-host.sh                    # Ubuntu host setup and Docker installation
├── setup-cloudflare.sh              # Cloudflare Tunnel installation
├── docker-compose.yml               # Nextcloud & MariaDB services
├── nextcloud-php.ini                # PHP configuration with Nextcloud tuning
├── nextcloud-config-template.php    # Nextcloud config.php recommendations
├── .env.example                     # Environment variables template
├── cloudflare-tunnel-config.yml     # Cloudflare Tunnel configuration
├── nextcloud-backup.sh              # Automated backup script
├── fstab-mounts-example.txt         # Example /etc/fstab entries
└── README.md                        # This file
```

## Prerequisites

- Ubuntu 22.04 LTS server with sudo access
- Two hard drives (one for data, one for backup)
- Cloudflare account (free tier supported) for external access
- Domain registered with Cloudflare

## Quick Start

### Step 1: Initial Host Setup

```bash
# On your Ubuntu server, clone or copy these files
# Then run the host setup script
sudo bash setup-host.sh

# Follow the prompts and answer any configuration questions
```

This script will:
- Update system packages
- Install Docker and Docker Compose
- Create necessary directories
- Install and start Portainer
- Configure firewall rules

### Step 2: Configure Environment

```bash
# Copy environment template
cp .env.example .env

# Edit with your configuration
nano .env
```

**Important variables to configure:**
- `MYSQL_ROOT_PASSWORD` - Strong password for MariaDB root
- `MYSQL_PASSWORD` - Strong password for Nextcloud DB user
- `NEXTCLOUD_ADMIN_PASSWORD` - Strong password for Nextcloud admin
- `NEXTCLOUD_DOMAIN` - Your domain (e.g., nextcloud.example.com)
- `NEXTCLOUD_TRUSTED_DOMAINS` - Both local IP and domain

### Step 3: Configure Disk Mounts

Edit `/etc/fstab` to permanently mount your drives:

```bash
sudo nano /etc/fstab
```

Add entries like:
```
/dev/sda1 /mnt/sda1 ext4 defaults,nofail 0 2
/dev/sdb1 /mnt/sdb1 ext4 defaults,nofail 0 2
```

Then mount:
```bash
sudo mount -a
```

### Step 4: Deploy Nextcloud

```bash
# Make sure you're in the nextcloud directory with docker-compose.yml
docker-compose up -d

# Check logs
docker-compose logs -f app

# Wait for Nextcloud to be ready (2-5 minutes)
```

Access Nextcloud at: `http://localhost:8080` or `http://SERVER_IP:8080`

### Step 5: Setup Cloudflare Tunnel (Optional but Recommended)

```bash
# Install cloudflared
sudo bash setup-cloudflare.sh

# Create a tunnel
sudo cloudflared tunnel create nextcloud

# Copy your tunnel ID from the output

# Edit the Cloudflare config
sudo nano ~/.cloudflared/config.yml
# Replace YOUR_TUNNEL_ID with your actual tunnel ID

# Route DNS
sudo cloudflared tunnel route dns nextcloud nextcloud.yourdomain.com

# Install as service
sudo cloudflared service install

# Start service
sudo systemctl start cloudflared

# Check status
cloudflared tunnel list
```

### Step 6: Setup Automated Backups

```bash
# Make backup script executable
chmod +x nextcloud-backup.sh

# Test the backup
sudo ./nextcloud-backup.sh

# Add to crontab for daily backups at 2 AM
sudo crontab -e
# Add line: 0 2 * * * /path/to/nextcloud-backup.sh
```

## Configuration Details

### Docker Compose

The `docker-compose.yml` includes:
- **MariaDB database** with optimized settings
- **Nextcloud app** with all mounting points
- **Health checks** for both services
- **Network isolation** for security
- **Automatic restarts** on failure

### PHP Configuration (nextcloud-php.ini)

Pre-configured with:
- 1GB upload limit
- 1GB POST limit
- 1-hour execution timeout
- 2GB memory limit
- Gzip compression enabled

### Nextcloud Config (nextcloud-config-template.php)

Includes recommendations for:
- Trusted domains
- HTTPS protocol override
- Preview generation
- APCu caching
- Security settings
- Logging configuration

## Management

### Using Portainer

Access Portainer GUI at: `https://SERVER_IP:9443`

- Monitor containers in real-time
- View logs and resource usage
- Update Nextcloud version easily (pull new image, recreate container)

### Command Line

```bash
# View status
docker-compose ps

# View logs
docker-compose logs -f app      # Nextcloud logs
docker-compose logs -f db       # Database logs

# Restart services
docker-compose restart

# Stop containers
docker-compose down

# Update Nextcloud version
# 1. Edit .env and change NEXTCLOUD_VERSION
# 2. Pull new image: docker-compose pull
# 3. Restart: docker-compose up -d
```

## Updating Nextcloud

### Easy Update via IaC

```bash
# Edit .env
nano .env

# Change NEXTCLOUD_VERSION (e.g., from "31" to "32")
NEXTCLOUD_VERSION=32

# Pull new image and restart (no data loss!)
docker-compose pull
docker-compose up -d

# Check logs for successful update
docker-compose logs -f app
```

The beauty of this setup is that all Nextcloud data, configuration, and database are on your mounted drives, so updates are completely reversible and safe.

## Troubleshooting

### Nextcloud not accessible

1. Check container status:
   ```bash
   docker-compose ps
   ```

2. Check logs:
   ```bash
   docker-compose logs app
   ```

3. Verify firewall allows port 8080:
   ```bash
   sudo ufw status
   ```

### Database connection errors

1. Check DB is healthy:
   ```bash
   docker-compose logs db
   ```

2. Verify environment variables match in `.env`

3. Check database credentials in Nextcloud admin:
   - Click your user icon → Settings → System
   - Check "System → Database / Database name"

### Cloudflare Tunnel not working

1. Check tunnel status:
   ```bash
   sudo cloudflared tunnel list
   ```

2. Check tunnel logs:
   ```bash
   sudo systemctl status cloudflared
   sudo journalctl -u cloudflared -f
   ```

3. Verify config.yml tunnel ID matches:
   ```bash
   sudo cloudflared tunnel list
   ```

4. Test connection:
   ```bash
   curl -I https://nextcloud.yourdomain.com
   ```

### Backup issues

1. Check source and destination are mounted:
   ```bash
   mount | grep mnt
   ```

2. Check disk space:
   ```bash
   df -h
   ```

3. Run backup manually to see errors:
   ```bash
   sudo /path/to/nextcloud-backup.sh
   ```

4. Check backup logs:
   ```bash
   sudo tail -f /var/log/nextcloud-backup.log
   ```

## Security Recommendations

1. **Use strong passwords** for all components (DB, Admin, Cloudflare tokens)
2. **Enable Nextcloud 2FA** in Settings → Security
3. **Configure Cloudflare Security Settings**:
   - Enable WAF rules
   - Set up rate limiting
   - Enable DDoS protection
4. **Regular backups** (both rsync and Nextcloud backup app)
5. **Keep systems updated**:
   ```bash
   sudo apt update && sudo apt upgrade -y
   docker-compose pull && docker-compose up -d
   ```
6. **Monitor logs regularly**:
   ```bash
   docker-compose logs -f
   ```

## Advanced Configuration

### Custom Themes

Place theme files in: `/mnt/sda1/nextcloud/app/theme/`

### Nextcloud Apps

Apps can be installed from Nextcloud GUI or by placing them in:
`/mnt/sda1/nextcloud/app/custom_apps/`

### SSL Certificates

If using Let's Encrypt or custom certs, ensure they're in the right location and configured in Apache/Nginx if running inside container.

### Multiple Domains

Update in `.env`:
```
NEXTCLOUD_TRUSTED_DOMAINS=192.168.1.65:8080,nextcloud.example.com,nextcloud.example.org
```

## Maintenance Tasks

### Daily
- Monitor Nextcloud health: https://nextcloud.yourdomain.com/status.php
- Check backup logs: `tail -f /var/log/nextcloud-backup.log`

### Weekly
- Review Nextcloud admin panel for warnings
- Check available disk space: `df -h`

### Monthly
- Update container images: `docker-compose pull`
- Review Cloudflare analytics and security
- Verify backups are working

### Quarterly
- Update Ubuntu system packages: `sudo apt update && sudo apt upgrade`
- Review and update Nextcloud configuration
- Test restore from backup

## File Locations Reference

| Path | Purpose |
|------|---------|
| `/mnt/sda1/nextcloud/nextcloud` | Nextcloud application files |
| `/mnt/sda1/nextcloud/app/data` | User files and data |
| `/mnt/sda1/nextcloud/app/config` | Nextcloud configuration |
| `/mnt/sda1/nextcloud/app/custom_apps` | Custom/third-party apps |
| `/mnt/sda1/nextcloud/db` | MariaDB database files |
| `/mnt/sdb1/nextcloud` | Backup copy (rsync) |
| `/root/.cloudflared/` | Cloudflare tunnel config |
| `/var/log/nextcloud-backup.log` | Backup script logs |

## Support and Resources

- Nextcloud Official Docs: https://docs.nextcloud.com
- Docker Documentation: https://docs.docker.com
- Cloudflare Tunnel Docs: https://developers.cloudflare.com/cloudflare-one/connections/connect-apps
- Portainer Documentation: https://docs.portainer.io
- MariaDB Documentation: https://mariadb.com/kb/

## License

These installation scripts are provided as-is for personal use on your home lab setup.

## Key Improvements Over Manual Setup

✅ **Declarative Infrastructure** - All configuration in code  
✅ **Reproducible** - Same setup every time  
✅ **Versionable** - Track changes in git  
✅ **Scalable** - Easy to replicate to other systems  
✅ **Maintainable** - Clear documentation and structure  
✅ **Safe Updates** - Update Nextcloud with one variable change  
✅ **Automated Backups** - One cron job, no manual intervention  
✅ **Security** - Configuration best practices built-in  

---

**Last Updated:** March 2026
**Tested On:** Ubuntu 22.04 LTS
**Nextcloud Versions:** 31+
