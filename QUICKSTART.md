# Nextcloud Infrastructure as Code - Complete Setup Guide

## 📋 Project Overview

This is a complete Infrastructure as Code (IaC) setup for running Nextcloud on Ubuntu 22.04 with Docker, Cloudflare Tunnel, and automated backups. Every step of your manual setup has been converted to code.

---

## 📁 File Structure and Purpose

### Core Deployment Files

| File | Purpose | When to Use |
|------|---------|------------|
| **setup-host.sh** | Ubuntu host setup - Install Docker, Docker Compose, Portainer | Run first on fresh Ubuntu 22.04 server |
| **docker-compose.yml** | Nextcloud and MariaDB container definitions | Main deployment file, run with `docker-compose up -d` |
| **.env.example** | Template for environment configuration | Copy to `.env` and fill with your values |
| **.env** | Your actual configuration (create from .env.example) | Keep secret, never commit to git |
| **deploy.sh** | Interactive deployment wizard | Guide through entire setup process |
| **maintenance.sh** | Menu-driven maintenance tool | Daily operations, updates, monitoring |

### Configuration Files

| File | Purpose |
|------|---------|
| **nextcloud-php.ini** | PHP configuration with upload/memory/timeout tuning |
| **nextcloud-config-template.php** | Recommended Nextcloud config.php settings |
| **cloudflare-tunnel-config.yml** | Cloudflare Tunnel configuration template |

### Backup & Monitoring

| File | Purpose |
|------|---------|
| **nextcloud-backup.sh** | rsync script for daily backups to /mnt/sdb1 |
| **nextcloud-backup-systemd-example.txt** | Setup automated backups with systemd timers |
| **MONITORING.md** | Health checks, performance tuning, alerting |

### Documentation

| File | Purpose |
|------|---------|
| **README.md** | Complete setup guide and reference documentation |
| **TROUBLESHOOTING.md** | Problem diagnosis and solutions |
| **fstab-mounts-example.txt** | How to permanently mount disks |

### Extras

| File | Purpose |
|------|---------|
| **setup-cloudflare.sh** | Install cloudflared daemon for tunnel |
| **docker-compose.override.yml.example** | Template for environment-specific overrides |
| **.gitignore** | Prevent secrets from being committed |

---

## 🚀 Quick Start (TL;DR)

```bash
# 1. Run on fresh Ubuntu 22.04 server
sudo bash setup-host.sh

# 2. Create and configure your environment
cp .env.example .env
nano .env  # Fill in your passwords and domain

# 3. Setup disk mounts (edit /etc/fstab)
sudo nano /etc/fstab
# Add mount points, then: sudo mount -a

# 4. Deploy Nextcloud
bash deploy.sh
# Or manually: docker-compose up -d

# 5. Access at: http://localhost:8080

# 6. (Optional) Setup Cloudflare Tunnel
sudo bash setup-cloudflare.sh

# 7. (Optional) Setup automated backups
sudo chmod +x nextcloud-backup.sh
# Add to crontab: 0 2 * * * /path/to/nextcloud-backup.sh
```

---

## 📊 What's Automated

### ✅ Host OS Setup (`setup-host.sh`)
- [x] System package updates
- [x] Docker installation and configuration
- [x] Docker Compose installation
- [x] Portainer installation (web UI for containers)
- [x] Directory creation
- [x] Firewall rules (ufw)
- [x] Systemd service configuration

### ✅ Nextcloud Deployment (`docker-compose.yml`)
- [x] MariaDB database optimization
- [x] Nextcloud app configuration
- [x] Volume mounting for persistent data
- [x] Health checks and monitoring
- [x] Network isolation
- [x] Automatic restart policy
- [x] PHP tuning (upload limits, memory, timeouts)

### ✅ Configuration as Code
- [x] Environment variables for easy customization
- [x] Nextcloud trusted domains setup
- [x] HTTPS protocol override
- [x] Preview generation and caching
- [x] Security settings
- [x] Logging configuration

### ✅ Backup Automation (`nextcloud-backup.sh`)
- [x] Daily rsync to secondary drive
- [x] Preserves permissions and timestamps
- [x] Removes deleted files from backup
- [x] Progress tracking and logging
- [x] systemd timer support

### ✅ External Access (`setup-cloudflare.sh`)
- [x] Cloudflare Tunnel installation
- [x] Configuration for domain routing
- [x] Optional SSH access through tunnel
- [x] Automatic daemon management

### ✅ Maintenance Tools (`maintenance.sh`)
- [x] Container status monitoring
- [x] Log viewing and analysis
- [x] Container restart management
- [x] Nextcloud version updates (one command!)
- [x] Database optimization
- [x] Disk space monitoring
- [x] Docker cleanup

---

## 📝 Configuration Checklist

Before deploying, you need:

- [ ] Ubuntu 22.04 LTS server (VM or bare metal)
- [ ] Two hard drives (sda1 for data, sdb1 for backup)
- [ ] Sudo access on the server
- [ ] Cloudflare account (free tier OK) with domain
- [ ] Passwords ready for:
  - [ ] MariaDB root password
  - [ ] Nextcloud database user password
  - [ ] Nextcloud admin password
- [ ] Domain name pointing to Cloudflare
- [ ] Disk space: ≥100GB recommended

---

## 🔐 Security Features

| Feature | Implementation |
|---------|-----------------|
| **HTTPS Enforcement** | Protocol override in config |
| **Trusted Domains** | Configured in .env |
| **Strong Passwords** | Generated and stored in .env |
| **Database Isolation** | MariaDB on internal network only |
| **Secrets Management** | .env file (not in git) |
| **Cloudflare DDoS** | Free tier protection included |
| **Firewall** | Configured in setup-host.sh |
| **Container Isolation** | Docker networks and volumes |
| **APCu Caching** | Built-in performance + security |

---

## 📈 Performance Tuning Included

All pre-configured in the setup:

- PHP memory limit: 2GB
- File upload limit: 1GB
- POST size limit: 1GB
- Max execution time: 3600s
- APCu caching enabled
- Database optimization flags
- Gzip compression enabled

---

## 🔄 Version Updates Made Easy

**Before (Manual):**
1. SSH into server
2. Stop containers manually
3. Manually check for Nextcloud updates
4. Back up database
5. Update container
6. Verify everything works
7. Roll back if broken

**After (IaC):**
```bash
# Edit one line in .env
NEXTCLOUD_VERSION=32

# Two commands
docker-compose pull
docker-compose up -d

# Done! No data loss, fully reversible
```

---

## 📊 File Locations

| Path | Contains | Purpose |
|------|----------|---------|
| `/mnt/sda1/nextcloud/` | Primary data | All Nextcloud files and user data |
| `/mnt/sdb1/nextcloud/` | Backup copy | Daily rsync backup |
| `~/.cloudflared/` | Cloudflare config | Tunnel credentials and config |
| `/var/log/nextcloud-backup.log` | Backup logs | Backup operation history |
| `/var/lib/docker/volumes/` | Portainer data | Container management data |

---

## 🤔 FAQ

### Q: Do I need to edit `/etc/fstab` manually?
**A:** Yes, the setup-host.sh creates the mount directories but doesn't modify fstab. See fstab-mounts-example.txt for help.

### Q: Can I update Nextcloud easily?
**A:** Yes! Just change `NEXTCLOUD_VERSION` in .env, then run:
```bash
docker-compose pull && docker-compose up -d
```
Updates are automatic and safe - all data stays on your drives.

### Q: What if something goes wrong?
**A:** See TROUBLESHOOTING.md for solutions to common issues. All data is persistent on mounted drives, so you can always `docker-compose down` and try again.

### Q: Do I need to pay for Cloudflare?
**A:** Free tier includes tunnels! No payment needed for basic setup.

### Q: How much disk space do I need?
**A:** Minimum 100GB recommended (depending on your data). Primary disk (sda1) needs space for Nextcloud data, backup disk (sdb1) should be equal or larger.

### Q: Can I run multiple Nextcloud instances?
**A:** Not with this setup without modifications, but you could duplicate it in a different directory with different ports.

### Q: What about Nextcloud apps?
**A:** Install from Nextcloud admin panel. Custom apps can be placed in `/mnt/sda1/nextcloud/app/custom_apps/`

### Q: Is this suitable for production?
**A:** Yes, with these considerations:
- Use strong passwords for all services
- Enable Nextcloud 2FA in admin panel
- Regular backups (included!)
- Monitor disk space
- Keep Nextcloud updated
- Use Cloudflare WAF rules for extra protection

---

## 📞 Support Resources

- **Nextcloud Docs**: https://docs.nextcloud.com
- **Docker Docs**: https://docs.docker.com
- **Cloudflare Docs**: https://developers.cloudflare.com/cloudflare-one/connections/connect-apps
- **Portainer Docs**: https://docs.portainer.io
- **MariaDB Docs**: https://mariadb.com/kb/

---

## 🤖 What Each Script Does

### setup-host.sh
```
Updates System → Install Docker → Install Docker Compose → 
Create Directories → Install Portainer → Configure Firewall
```

### deploy.sh
```
Pre-flight Checks → Load Config → Verify Mounts → 
Pull Images → Start Containers → Verify Status
```

### maintenance.sh
```
Interactive Menu → Provides:
- Status checking
- Log viewing
- Container management
- Version updates
- Database optimization
- Disk monitoring
- Docker cleanup
```

### nextcloud-backup.sh
```
Sync /mnt/sda1 → /mnt/sdb1 via rsync with:
- Preserving permissions
- Deleting removed files
- Logging output
- Progress tracking
```

---

## 🎯 Next Steps After Initial Setup

1. **Access Nextcloud** at http://localhost:8080
2. **Complete initial setup** in the web UI (takes a few seconds)
3. **Log in** with credentials from .env
4. **Configure Cloudflare Tunnel** for external access (setup-cloudflare.sh)
5. **Setup automated backups** (add to crontab)
6. **Access Portainer** at https://localhost:9443 for container management
7. **Review MONITORING.md** for health checks and maintenance
8. **Read TROUBLESHOOTING.md** as a reference for future issues

---

## 📚 Key Files to Remember

- **`.env`** - Your passwords and configuration (KEEP SECRET!)
- **`docker-compose.yml`** - The heart of your deployment
- **`setup-host.sh`** - Must run first on new system
- **`maintenance.sh`** - Your daily management tool
- **`README.md`** - Comprehensive documentation
- **`TROUBLESHOOTING.md`** - When things go wrong

---

## ✨ Key Improvements Over Manual Setup

| Aspect | Manual | IaC (This Setup) |
|--------|--------|-----------------|
| Time to Deploy | 2-4 hours | 15-30 minutes |
| Reproducibility | Inconsistent | Identical every time |
| Documentation | Manual notes | Built-in code comments |
| Version Updates | Complex, error-prone | One command (change version in .env) |
| Backup Setup | Manual rsync | Automated script + systemd timer |
| Disaster Recovery | Risky, time-consuming | Data always on persistent volumes |
| Scaling | Hard to replicate | Copy files, change config, deploy |
| Security | Easy to miss steps | Best practices built-in |
| Maintenance | Manual tasks | Automated with maintenance.sh |

---

## 🎓 Learning Outcomes

By using this setup, you'll learn:
- Docker and Docker Compose basics
- Infrastructure as Code principles
- Bash scripting for automation
- System administration
- Nextcloud configuration
- Cloudflare Tunnel setup
- Backup strategies
- Linux service management

---

## 📄 License

These scripts and configurations are provided for personal use on your home lab. Modify and use freely!

---

**Happy Nextcloud hosting! 🚀**

For questions or issues, see TROUBLESHOOTING.md or visit the Nextcloud community forums.

---

**Last Updated**: March 8, 2026
**Version**: 1.0
**Tested On**: Ubuntu 22.04 LTS, Docker 24+, Nextcloud 31+
