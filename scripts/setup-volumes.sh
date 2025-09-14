#!/bin/bash

# Script to setup and manage Docker volumes for the Task Manager application
# This script provides utilities for volume management and backup

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Volume names
POSTGRES_VOLUME="task_manager_postgres_data"
PGADMIN_VOLUME="task_manager_pgadmin_data"

# Function to create volumes
create_volumes() {
    print_status "Creating Docker volumes..."
    
    # Create PostgreSQL data volume
    if docker volume inspect $POSTGRES_VOLUME >/dev/null 2>&1; then
        print_warning "Volume $POSTGRES_VOLUME already exists"
    else
        docker volume create $POSTGRES_VOLUME
        print_status "Created volume: $POSTGRES_VOLUME"
    fi
    
    # Create pgAdmin data volume
    if docker volume inspect $PGADMIN_VOLUME >/dev/null 2>&1; then
        print_warning "Volume $PGADMIN_VOLUME already exists"
    else
        docker volume create $PGADMIN_VOLUME
        print_status "Created volume: $PGADMIN_VOLUME"
    fi
}

# Function to list volumes
list_volumes() {
    print_status "Listing Task Manager volumes:"
    docker volume ls | grep "task_manager" || print_warning "No Task Manager volumes found"
}

# Function to inspect volumes
inspect_volumes() {
    print_status "Inspecting volumes..."
    
    if docker volume inspect $POSTGRES_VOLUME >/dev/null 2>&1; then
        echo "PostgreSQL Volume Details:"
        docker volume inspect $POSTGRES_VOLUME
    fi
    
    if docker volume inspect $PGADMIN_VOLUME >/dev/null 2>&1; then
        echo "pgAdmin Volume Details:"
        docker volume inspect $PGADMIN_VOLUME
    fi
}

# Function to backup PostgreSQL data
backup_postgres() {
    local backup_file="postgres_backup_$(date +%Y%m%d_%H%M%S).sql"
    print_status "Creating PostgreSQL backup: $backup_file"
    
    # Check if postgres container is running
    if ! docker ps | grep -q "task-manager-db"; then
        print_error "PostgreSQL container is not running. Please start the services first."
        exit 1
    fi
    
    # Create backup directory if it doesn't exist
    mkdir -p ./backups
    
    # Create backup
    docker exec task-manager-db pg_dump -U postgres taskdb > "./backups/$backup_file"
    print_status "Backup created successfully: ./backups/$backup_file"
}

# Function to restore PostgreSQL data
restore_postgres() {
    local backup_file=$1
    
    if [ -z "$backup_file" ]; then
        print_error "Please provide backup file path"
        echo "Usage: $0 restore <backup_file>"
        exit 1
    fi
    
    if [ ! -f "$backup_file" ]; then
        print_error "Backup file not found: $backup_file"
        exit 1
    fi
    
    print_warning "This will restore the database from backup. Continue? (y/N)"
    read -r response
    if [[ ! "$response" =~ ^[Yy]$ ]]; then
        print_status "Restore cancelled"
        exit 0
    fi
    
    # Check if postgres container is running
    if ! docker ps | grep -q "task-manager-db"; then
        print_error "PostgreSQL container is not running. Please start the services first."
        exit 1
    fi
    
    print_status "Restoring PostgreSQL from backup: $backup_file"
    docker exec -i task-manager-db psql -U postgres taskdb < "$backup_file"
    print_status "Restore completed successfully"
}

# Function to clean volumes
clean_volumes() {
    print_warning "This will remove all Task Manager volumes and data. Continue? (y/N)"
    read -r response
    if [[ ! "$response" =~ ^[Yy]$ ]]; then
        print_status "Clean cancelled"
        exit 0
    fi
    
    print_status "Stopping containers..."
    docker-compose down
    
    print_status "Removing volumes..."
    docker volume rm $POSTGRES_VOLUME $PGADMIN_VOLUME 2>/dev/null || true
    print_status "Volumes cleaned successfully"
}

# Function to show volume usage
show_usage() {
    print_status "Volume disk usage:"
    docker system df -v | grep -E "(VOLUME NAME|task_manager)" || print_warning "No Task Manager volumes found"
}

# Main script logic
case "${1:-help}" in
    create)
        create_volumes
        ;;
    list)
        list_volumes
        ;;
    inspect)
        inspect_volumes
        ;;
    backup)
        backup_postgres
        ;;
    restore)
        restore_postgres "$2"
        ;;
    clean)
        clean_volumes
        ;;
    usage)
        show_usage
        ;;
    help|*)
        echo "Task Manager Volume Management Script"
        echo ""
        echo "Usage: $0 {create|list|inspect|backup|restore|clean|usage|help}"
        echo ""
        echo "Commands:"
        echo "  create   - Create Docker volumes"
        echo "  list     - List Task Manager volumes"
        echo "  inspect  - Show detailed volume information"
        echo "  backup   - Create PostgreSQL database backup"
        echo "  restore  - Restore PostgreSQL from backup file"
        echo "  clean    - Remove all volumes (WARNING: destroys data)"
        echo "  usage    - Show volume disk usage"
        echo "  help     - Show this help message"
        echo ""
        echo "Examples:"
        echo "  $0 create"
        echo "  $0 backup"
        echo "  $0 restore ./backups/postgres_backup_20231201_120000.sql"
        ;;
esac
