# Nextcloud Health Check and Monitoring Guide

## Quick Health Check Commands

### Check Container Status
```bash
docker-compose ps
```

### Check Nextcloud Status Endpoint
```bash
curl http://localhost:8080/status.php
```

Expected output:
```json
{
  "installed": true,
  "maintenance": false,
  "needsDbUpgrade": false,
  "version": "31.0.0",
  "versionstring": "31.0.0",
  "edition": "Community",
  "productname": "Nextcloud"
}
```

### Check Database Connectivity
```bash
docker-compose logs db | tail -20
```

### Check Nextcloud Logs
```bash
docker-compose logs app | tail -20
```

## Detailed Health Checks

### 1. Container Health Status
```bash
docker-compose ps --format "table {{.Names}}\t{{.Status}}"
```

### 2. Resource Usage
```bash
docker stats --no-stream nextcloud-app nextcloud-db
```

### 3. Volume Usage
```bash
docker volume ls
docker volume inspect portainer_data
```

### 4. Network Status
```bash
docker network inspect nextcloud-network
```

## Nextcloud Admin Panel Health Checks

1. Log in to Nextcloud: `https://nextcloud.yourdomain.com`
2. Click user menu (top right) → Settings
3. Navigate to Administration → Overview
4. Look for:
   - ✓ PHP version (8.0+)
   - ✓ Database version (MariaDB 10.6+)
   - ✓ PHP memory limit
   - ✓ Maximum file upload size
   - ✓ Slow database queries

## Monitoring Checklist

### Daily Checks
- [ ] Nextcloud accessible: `curl -I https://nextcloud.yourdomain.com`
- [ ] No errors in admin panel
- [ ] Backup logs look healthy: `tail -f /var/log/nextcloud-backup.log`
- [ ] Disk space adequate: `df -h`

### Weekly Checks
- [ ] Review Nextcloud security warnings in admin panel
- [ ] Check disk usage trend: `du -sh /mnt/sda1/nextcloud`
- [ ] Verify backups exist and are recent: `ls -lh /mnt/sdb1/nextcloud`
- [ ] Check system updates available: `apt list --upgradable`

### Monthly Checks
- [ ] Update container images: `docker-compose pull`
- [ ] Review MariaDB slow query log
- [ ] Test restore from backup
- [ ] Review Cloudflare analytics
- [ ] Check for available Nextcloud app updates

## Common Issues and Solutions

### Issue: Nextcloud Shows "Under Maintenance" Mode

**Cause**: Nextcloud is updating or encountered an error
**Solution**:
```bash
# Check logs
docker-compose logs app -f

# Wait for update to complete (5-15 minutes)
# If stuck, manually set maintenance off:
docker-compose exec app php occ maintenance:mode --off
```

### Issue: Database Connection Error

**Symptoms**: "Can't connect to database" error
**Solution**:
```bash
# Check database container
docker-compose logs db

# Verify environment variables in .env
grep MYSQL .env

# Restart database
docker-compose restart db
```

### Issue: Slow Performance

**Symptoms**: High CPU/Memory usage, slow requests
**Causes**: 
- Missing APCu cache
- Slow database
- High file operations
**Solutions**:
```bash
# Check Nextcloud admins panel for warnings
# Enable APCu (built into Nextcloud Docker image)
# Check database: docker-compose exec db mariadb-admin -u root -p VERSION

# Run database optimization (from maintenance.sh)
# Consider adding Redis for caching
```

### Issue: Disk Space Running Out

**Solution**:
```bash
# See disk usage
df -h /mnt/sda1 /mnt/sdb1

# Find large files/folders
du -sh /mnt/sda1/nextcloud/app/data/* | sort -h | tail -10

# Clean up Nextcloud trash
# Log into Nextcloud → Files → Trash
# Empty trash to free space
```

## Performance Tuning

### Enable Object Store (for very large installations)

If you have massive file storage needs, consider using S3 or Minio.
See: https://docs.nextcloud.com/server/latest/admin_manual/configuration_files/primary_storage.html

### Database Query Optimization

```bash
# Enable slow query log
docker-compose exec db mariadb-admin -u root -p -e "SET GLOBAL slow_query_log = 'ON';"

# Check slow queries
docker-compose exec db tail -f /var/lib/mysql/slowquery.log
```

### Enable Full Text Search

For better search performance with large file bases:
```bash
# Log into admin panel
# Settings → Administration → System → Search Options
# Enable Elasticsearch (if deployed)
```

## Alerting and Notifications

### Set Up Email Notifications

1. Log into Nextcloud admin panel
2. Settings → Administration → Email
3. Configure SMTP settings (add to .env if needed)
4. Enable notification emails for errors

### Set Up Log Monitoring

```bash
# Real-time log monitoring
docker-compose logs -f app

# Log filtering for errors
docker-compose logs app | grep -i error

# Send logs to syslog
# Add to docker-compose.yml: log driver: syslog
```

## Regular Maintenance Commands

```bash
# Weekly system update
sudo apt update && sudo apt upgrade -y

# Monthly container update
docker-compose pull
docker-compose up -d

# Quarterly database maintenance
docker-compose exec db mariadb-admin -u root -p optimize all

# Monthly Nextcloud maintenance
docker-compose exec app php occ maintenance:mode --off
docker-compose exec app php occ files:repair-tree
docker-compose exec app php occ db:add-missing-indices
docker-compose exec app php occ db:convert-filecache-bigint
```

## Useful Monitoring Scripts

### Create auto-restart script if container dies:

```bash
#!/bin/bash
while true; do
    if ! docker ps | grep nextcloud-app > /dev/null; then
        echo "Container down, restarting..."
        docker-compose up -d
    fi
    sleep 60
done
```

Save as `auto-restart.sh` and add to cron:
```bash
@reboot /path/to/auto-restart.sh &
```

## Dashboard Recommendation

For comprehensive monitoring, consider:

1. **Portainer** (included): Web UI for container management
2. **Prometheus** (advanced): Metrics collection
3. **Grafana** (advanced): Visualization
4. **Nextcloud built-in**: Admin panel → Monitoring section

## Health Check Endpoints

### Nextcloud Status Endpoint
```
GET /status.php
```
Returns JSON with system status

### Database Health
```bash
docker-compose exec db mysqladmin -u root -p ping
```

### Docker Health Checks
```bash
docker inspect --format='{{json .State.Health}}' nextcloud-app
docker inspect --format='{{json .State.Health}}' nextcloud-db
```

## Reference: Expected Health Status

| Component | Expected Status | Check Command |
|-----------|-----------------|---------------|
| App Container | Healthy | `docker ps` |
| Database | Healthy | `docker ps` |
| Nextcloud App | Running | Check admin panel |
| Disk Space | >10% free | `df -h` |
| Memory Usage | <90% | `docker stats` |
| Backup Status | Recent | `ls -lh /mnt/sdb1/` |
| Cloudflare Tunnel | Active | `cloudflared tunnel list` |

## When to Seek Help

If you see these warnings:
- ❌ File integrity warnings → Run: `php occ files:scan --all`
- ❌ PHP version too old → Update Ubuntu: `sudo apt upgrade php*`
- ❌ Database warnings → Check MariaDB logs
- ❌ Memory warnings → Increase memory limit in .env
- ❌ Disk space warnings → Clean up old files or expand storage

## Additional Resources

- Nextcloud Admin Manual: https://docs.nextcloud.com/server/latest/admin_manual/
- Nextcloud Performance Tuning: https://docs.nextcloud.com/server/latest/admin_manual/installation/performance_tuning.html
- Docker Best Practices: https://docs.docker.com/develop/dev-best-practices/
- MariaDB Documentation: https://mariadb.com/kb/
