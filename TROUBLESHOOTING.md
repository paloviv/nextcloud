# Nextcloud IaC Troubleshooting Guide

## Table of Contents
1. [Deployment Issues](#deployment-issues)
2. [Connectivity Issues](#connectivity-issues)
3. [Database Issues](#database-issues)
4. [Performance Issues](#performance-issues)
5. [Cloudflare Tunnel Issues](#cloudflare-tunnel-issues)
6. [Backup Issues](#backup-issues)

---

## Deployment Issues

### Issue: Docker not found after running setup-host.sh

**Symptoms**: `command not found: docker` or `docker: command not found`

**Solution**:
```bash
# Check if Docker is installed
which docker

# If not, run setup script again
sudo bash setup-host.sh

# Add your user to docker group (optional, for non-sudo docker commands)
sudo usermod -aG docker $USER
newgrp docker
```

### Issue: Permission denied running docker-compose

**Symptoms**: `permission denied while trying to connect to Docker daemon`

**Solution**:
```bash
# Add user to docker group
sudo usermod -aG docker $USER

# Log out and back in, or run:
newgrp docker

# Verify
docker ps
```

### Issue: Containers won't start - "bind: address already in use"

**Symptoms**: Error about port 8080 or 9443 already in use

**Solution**:
```bash
# Check what's using the port
sudo lsof -i :8080
sudo lsof -i :9443

# Either kill the process or change port in docker-compose.yml
# To change Nextcloud port:
# Find: ports: - "8080:80"
# Change to: ports: - "8081:80"
# Then: docker-compose up -d
```

### Issue: .env file not found error

**Symptoms**: `source: no such file or directory` when running deploy.sh

**Solution**:
```bash
# Create .env from example
cp .env.example .env

# Edit with your values
nano .env

# Verify it exists and has values
grep -v "^#" .env | grep "="
```

### Issue: Nextcloud container exits immediately

**Symptoms**: `docker-compose ps` shows "Exited" status

**Solution**:
```bash
# Check container logs
docker-compose logs app

# Common causes:
# 1. Mount path doesn't exist
mkdir -p /mnt/sda1/nextcloud/{nextcloud,app/{custom_apps,config,data,theme}} /mnt/sda1/nextcloud/db

# 2. Insufficient permissions
sudo chmod -R 755 /mnt/sda1/nextcloud

# 3. Database not responding (wait longer)
docker-compose logs db

# Restart everything
docker-compose down
docker-compose up -d
```

---

## Connectivity Issues

### Issue: Cannot access Nextcloud at localhost:8080

**Symptoms**: Connection refused or timeout

**Solution**:
```bash
# Check if containers are running
docker-compose ps

# Check if port is bound
sudo netstat -tlnp | grep 8080
# or
sudo lsof -i :8080

# If container is running, wait 2-5 minutes for Nextcloud to initialize
# Then check logs
docker-compose logs app | tail -20

# Try from inside container
docker-compose exec app curl http://localhost:80/index.php/login
```

### Issue: Cannot access from another machine on network

**Symptoms**: Cannot reach `http://SERVER_IP:8080`

**Solution**:
```bash
# Check firewall
sudo ufw status
sudo ufw allow 8080/tcp

# Check what IP your server is actually on
ip addr | grep "inet " | grep -v 127.0.0.1

# Test from server itself
curl http://localhost:8080

# Test from another machine
curl http://192.168.1.65:8080  # Use your actual IP
```

### Issue: Nextcloud shows "untrusted domain" warning

**Symptoms**: Yellow warning banner in Nextcloud

**Solution**:
```bash
# Add the domain to trusted_domains in .env
# Edit .env:
NEXTCLOUD_TRUSTED_DOMAINS=192.168.1.65:8080,nextcloud.palovi.org,mynewdomain.com

# Restart
docker-compose down
docker-compose up -d
```

---

## Database Issues

### Issue: "Can't connect to database" error

**Symptoms**: Red error box in Nextcloud admin panel

**Solution**:
```bash
# Check database container is running
docker-compose ps db

# Check logs for database errors
docker-compose logs db | tail -20

# Verify credentials in .env match docker-compose.yml
grep MYSQL .env

# Test database connection
docker-compose exec db mysql -u nextcloud -p -h localhost nextcloud -e "SELECT 1;"

# Restart database
docker-compose restart db
```

### Issue: Database initialization is slow

**Symptoms**: Nextcloud stuck on setup page for 10+ minutes

**Solution**:
```bash
# This is normal for first run!
# Wait patiently, check logs
docker-compose logs -f app

# Database initialization can take 5-15 minutes

# If still stuck after 30 minutes:
docker-compose logs db | tail -50
```

### Issue: "MySQL has gone away" errors

**Symptoms**: Intermittent database connection errors

**Solution**:
```bash
# Increase wait timeout in docker-compose.yml
# Add to db command:
# - --wait_timeout=28800
# - --max_allowed_packet=16M

# Or add to .env:
MYSQL_EXTRA_ARGS=--wait_timeout=28800

# Restart
docker-compose down
docker-compose up -d

# Check database health
docker-compose exec db mysqladmin -u root -p ping
```

---

## Performance Issues

### Issue: Nextcloud is slow or times out

**Symptoms**: Long loading times, 504 errors

**Solution**:
```bash
# Check resource usage
docker stats

# Check container logs for PHP errors
docker-compose logs app | grep -i error | tail -20

# Check database performance
docker-compose exec db mysql -u root -p -e "SHOW PROCESSLIST;"

# Increase PHP limits in docker-compose.yml:
# Add to app volumes:
# - ./nextcloud-php.ini:/usr/local/etc/php/conf.d/nextcloud.ini:ro

# Increase memory limit
docker-compose exec app php -d memory_limit=2048M /var/www/html/occ

# Consider enabling caching (APCu is built-in)
```

### Issue: High CPU/Memory usage

**Symptoms**: System becomes unresponsive

**Solution**:
```bash
# Check what's using resources
docker stats --format "table {{.Container}}\t{{.CPUPerc}}\t{{.MemUsage}}"

# Check Nextcloud for expensive operations
docker-compose logs app | grep -i "slow\|error"

# Disable background jobs temporarily
docker-compose exec app php occ background:cron

# Check cron jobs
docker-compose exec app php occ background:mode
```

### Issue: "Allowed memory exhausted" error

**Symptoms**: PHP memory limit exceeded

**Solution**:
```bash
# Increase memory limit in nextcloud-php.ini
# Change: memory_limit = 2048M
# Maybe increase to: memory_limit = 4096M

# Rebuild container
docker-compose down
docker-compose up -d

# Or from command line
docker-compose exec app php -m
docker-compose exec app php -i | grep memory
```

---

## Cloudflare Tunnel Issues

### Issue: Cloudflare tunnel not working

**Symptoms**: Cannot access from domain, tunnel shows inactive

**Solution**:
```bash
# Check tunnel status
sudo cloudflared tunnel list

# Check tunnel logs
sudo journalctl -u cloudflared -n 20 -f

# Verify config file exists
ls -la ~/.cloudflared/config.yml

# Test tunnel configuration
sudo cloudflared tunnel validate ~/.cloudflared/config.yml

# Restart cloudflared
sudo systemctl restart cloudflared
```

### Issue: "Bad Request" from Cloudflare

**Symptoms**: 400 error when accessing through Cloudflare domain

**Solution**:
```bash
# Check Cloudflare config has correct localhost:8080
cat ~/.cloudflared/config.yml

# Should include:
# - hostname: nextcloud.palovi.org
#   service: http://localhost:8080

# Restart tunnel
sudo systemctl restart cloudflared

# Test direct access still works
curl http://localhost:8080
```

### Issue: DNS not routing through tunnel

**Symptoms**: Domain doesn't resolve or goes to wrong IP

**Solution**:
```bash
# Check DNS is configured
sudo cloudflared tunnel route dns nextcloud nextcloud.palovi.org

# Verify in Cloudflare dashboard
# DNS → Records should show CNAME pointing to tunnel

# Test with dig
dig nextcloud.palovi.org
# Should show Cloudflare edge servers

# Flush local DNS cache
sudo resolvectl flush-caches
```

---

## Backup Issues

### Issue: Backup script fails with permission errors

**Symptoms**: `permission denied` when running nextcloud-backup.sh

**Solution**:
```bash
# Make script executable
chmod +x nextcloud-backup.sh

# Run with sudo
sudo ./nextcloud-backup.sh

# Check log
sudo tail -f /var/log/nextcloud-backup.log

# Ensure source is mounted
mount | grep sda1

# Check destination permissions
ls -ld /mnt/sdb1
```

### Issue: Backup takes too long

**Symptoms**: Backup script runs for hours

**Solution**:
```bash
# Check disk speed
dd if=/dev/zero of=/mnt/sdb1/testfile bs=1M count=100 oflag=direct

# Monitor rsync progress
sudo watch -n 1 'du -sh /mnt/sdb1/nextcloud'

# Run backup in background with nohup
nohup sudo ./nextcloud-backup.sh > backup.log 2>&1 &

# Limit rsync bandwidth (if needed)
# Add to nextcloud-backup.sh:
# --bwlimit=50000  (50MB/s limit)
```

### Issue: Backup destination disk is full

**Symptoms**: "No space left on device" in backup logs

**Solution**:
```bash
# Check disk usage
df -h /mnt/sdb1

# See what's using space
du -sh /mnt/sdb1/*

# Clean up old backups if using multiple versions
# Or expand disk space

# Run backup with --delete-excluded
# This removes old files that no longer exist in source
```

---

## General Diagnostics

### Collect system information:

```bash
#!/bin/bash
echo "=== System Info ==="
uname -a
df -h
free -h

echo "=== Docker Info ==="
docker --version
docker-compose --version
docker ps -a

echo "=== Mount Points ==="
mount | grep /mnt

echo "=== Network ==="
ip addr | grep inet
ss -tlnp | grep -E "8080|9443"

echo "=== Nextcloud Status ==="
curl -s http://localhost:8080/status.php | json_pp

echo "=== Recent Logs ==="
docker-compose logs --tail=30 app
```

Save this as `diagnostics.sh` and run when troubleshooting.

---

## Where to Find More Help

1. **Nextcloud Documentation**: https://docs.nextcloud.com
2. **Nextcloud Community Forums**: https://help.nextcloud.com
3. **Docker Documentation**: https://docs.docker.com
4. **Cloudflare Support**: https://support.cloudflare.com
5. **Your System Journal**: `sudo journalctl -n 100 -f`

---

## Emergency Procedures

### If Nextcloud is in maintenance mode and won't exit:

```bash
docker-compose exec app php occ maintenance:mode --off
```

### Restore from backup:

```bash
# Stop containers
docker-compose down

# Backup current data
sudo mv /mnt/sda1/nextcloud /mnt/sda1/nextcloud.broken

# Restore from backup
sudo cp -r /mnt/sdb1/nextcloud /mnt/sda1/

# Start containers
docker-compose up -d
```

### Reset everything (nuclear option):

```bash
# CAUTION: This deletes all data!
docker-compose down -v
rm -rf /mnt/sda1/nextcloud
rm -rf /mnt/sdb1/nextcloud
docker volume rm portainer_data

# Restart fresh
docker-compose up -d
```

---

**Last Updated**: March 2026
**Version**: 1.0

