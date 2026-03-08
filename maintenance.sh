#!/bin/bash
# Nextcloud Maintenance and Update Script
# Provides easy commands for common maintenance tasks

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
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
}

# Check if docker-compose.yml exists
if [ ! -f "docker-compose.yml" ]; then
    log_error "docker-compose.yml not found in current directory"
    exit 1
fi

# Display menu
show_menu() {
    echo ""
    echo "Nextcloud Maintenance Menu:"
    echo "  1) View container status"
    echo "  2) View Nextcloud logs"
    echo "  3) View database logs"
    echo "  4) Restart containers"
    echo "  5) Stop containers"
    echo "  6) Update Nextcloud version"
    echo "  7) Run database optimization"
    echo "  8) Check disk space"
    echo "  9) Clean up old Docker images"
    echo "  0) Exit"
    echo ""
    echo -n "Select option: "
}

# Function: View status
view_status() {
    log_section "CONTAINER STATUS"
    docker-compose ps
}

# Function: View Nextcloud logs
view_app_logs() {
    log_section "NEXTCLOUD LOGS (Ctrl+C to exit)"
    docker-compose logs -f app
}

# Function: View database logs
view_db_logs() {
    log_section "DATABASE LOGS (Ctrl+C to exit)"
    docker-compose logs -f db
}

# Function: Restart containers
restart_containers() {
    log_section "RESTARTING CONTAINERS"
    log_info "Stopping containers..."
    docker-compose down
    log_info "Starting containers..."
    docker-compose up -d
    sleep 5
    log_info "Containers restarted"
    docker-compose ps
}

# Function: Stop containers
stop_containers() {
    log_section "STOPPING CONTAINERS"
    read -p "Are you sure? (yes/no): " -r confirm
    if [[ $confirm =~ ^[Yy][Ee][Ss]$ ]]; then
        docker-compose down
        log_info "Containers stopped"
    else
        log_warn "Cancelled"
    fi
}

# Function: Update Nextcloud
update_nextcloud() {
    log_section "NEXTCLOUD UPDATE"
    
    if [ ! -f ".env" ]; then
        log_error ".env file not found"
        return
    fi
    
    # Source current version
    source .env
    log_info "Current Nextcloud version: $NEXTCLOUD_VERSION"
    echo ""
    echo "Latest stable versions: 31, 32, latest"
    echo ""
    read -p "Enter new version number: " -r new_version
    
    if [ -z "$new_version" ]; then
        log_error "No version specified"
        return
    fi
    
    # Backup current .env
    cp .env .env.backup
    log_info "Created backup: .env.backup"
    
    # Update version in .env
    sed -i "s/NEXTCLOUD_VERSION=.*/NEXTCLOUD_VERSION=$new_version/" .env
    
    log_warn "IMPORTANT: Nextcloud will update automatically on container restart"
    log_warn "This process can take 5-15 minutes depending on your installation size"
    echo ""
    read -p "Continue with update? (yes/no): " -r confirm
    
    if [[ $confirm =~ ^[Yy][Ee][Ss]$ ]]; then
        log_info "Pulling new Nextcloud image ($new_version)..."
        docker-compose pull
        
        log_info "Restarting Nextcloud (this may take several minutes)..."
        docker-compose up -d
        
        log_info "Waiting for update to complete..."
        sleep 30
        
        log_info "Nextcloud update in progress. Checking logs..."
        docker-compose logs app | tail -20
        
        log_warn "Monitor the update with: docker-compose logs -f app"
    else
        log_warn "Update cancelled. Restoring previous .env"
        mv .env.backup .env
    fi
}

# Function: Database optimization
optimize_db() {
    log_section "DATABASE OPTIMIZATION"
    
    log_warn "This will optimize the MariaDB database"
    log_warn "The process runs in the background and may take a few minutes"
    echo ""
    read -p "Continue? (yes/no): " -r confirm
    
    if [[ $confirm =~ ^[Yy][Ee][Ss]$ ]]; then
        log_info "Running database optimization..."
        docker-compose exec -T db mariadb-admin -u root -p$(grep MYSQL_ROOT_PASSWORD .env | cut -d= -f2) optimize all
        log_info "Database optimization complete"
    else
        log_warn "Cancelled"
    fi
}

# Function: Check disk space
check_disk() {
    log_section "DISK SPACE USAGE"
    
    echo "System disk:"
    df -h / | tail -1
    
    echo ""
    echo "Data disk (/mnt/sda1):"
    if [ -d "/mnt/sda1" ]; then
        df -h /mnt/sda1 | tail -1
    else
        log_warn "Not mounted"
    fi
    
    echo ""
    echo "Backup disk (/mnt/sdb1):"
    if [ -d "/mnt/sdb1" ]; then
        df -h /mnt/sdb1 | tail -1
    else
        log_warn "Not mounted"
    fi
    
    echo ""
    echo "Nextcloud data size:"
    if [ -d "/mnt/sda1/nextcloud" ]; then
        du -sh /mnt/sda1/nextcloud
    else
        log_warn "Not found"
    fi
}

# Function: Clean up Docker images
cleanup_docker() {
    log_section "DOCKER CLEANUP"
    
    log_warn "This will remove unused Docker images and containers"
    echo ""
    read -p "Continue? (yes/no): " -r confirm
    
    if [[ $confirm =~ ^[Yy][Ee][Ss]$ ]]; then
        log_info "Removing unused containers..."
        docker container prune -f
        
        log_info "Removing unused images..."
        docker image prune -f
        
        log_info "Cleanup complete"
    else
        log_warn "Cancelled"
    fi
}

# Main loop
clear
echo -e "${BLUE}╔════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║ NEXTCLOUD MAINTENANCE & UPDATE TOOL    ║${NC}"
echo -e "${BLUE}╚════════════════════════════════════════╝${NC}"

while true; do
    show_menu
    read -r choice
    
    case $choice in
        1) view_status ;;
        2) view_app_logs ;;
        3) view_db_logs ;;
        4) restart_containers ;;
        5) stop_containers ;;
        6) update_nextcloud ;;
        7) optimize_db ;;
        8) check_disk ;;
        9) cleanup_docker ;;
        0) log_info "Exiting"; exit 0 ;;
        *) log_error "Invalid option" ;;
    esac
done
