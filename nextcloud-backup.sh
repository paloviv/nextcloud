#!/bin/bash
# Nextcloud Backup Script
# Syncs data from /mnt/sda1/nextcloud to /mnt/sdb1/nextcloud using rsync
# Add to crontab for automated backups: 0 2 * * * /path/to/nextcloud-backup.sh

set -e

# Configuration
SOURCE="/mnt/sda1/nextcloud"
DESTINATION="/mnt/sdb1/nextcloud"
LOG_FILE="/var/log/nextcloud-backup.log"

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1" | tee -a "$LOG_FILE"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1" | tee -a "$LOG_FILE"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1" | tee -a "$LOG_FILE"
}

# Verify source exists
if [ ! -d "$SOURCE" ]; then
    log_error "Source directory $SOURCE does not exist"
    exit 1
fi

# Create destination if it doesn't exist
if [ ! -d "$DESTINATION" ]; then
    log_info "Creating destination directory: $DESTINATION"
    mkdir -p "$DESTINATION"
fi

log_info "========================================="
log_info "Nextcloud Backup Started"
log_info "========================================="
log_info "Source:      $SOURCE"
log_info "Destination: $DESTINATION"
log_info "Time:        $(date)"

# Run rsync with following options:
# -a: archive (preserves permissions, timestamps, etc)
# -v: verbose
# --delete: delete files in destination that no longer exist in source
# --progress: show progress
# --stats: show statistics
rsync -av \
    --delete \
    --progress \
    --stats \
    --exclude='.git' \
    --exclude='*.tmp' \
    "$SOURCE/" "$DESTINATION/"

RSYNC_EXIT=$?

if [ $RSYNC_EXIT -eq 0 ]; then
    log_info "========================================="
    log_info "Backup Completed Successfully"
    log_info "Backup Time: $(date)"
    log_info "========================================="
else
    log_error "Backup Failed with Exit Code: $RSYNC_EXIT"
    exit $RSYNC_EXIT
fi
