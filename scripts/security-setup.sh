#!/bin/bash

# Security setup script for Task Manager Docker environment
# This script implements security best practices and hardening

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

print_header() {
    echo -e "${BLUE}=== $1 ===${NC}"
}

print_status() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Function to generate secure passwords
generate_password() {
    local length=${1:-16}
    openssl rand -base64 $length | tr -d "=+/" | cut -c1-$length
}

# Function to check if .env file exists and create from template
setup_env_file() {
    print_header "Environment File Setup"
    
    if [ ! -f ".env" ]; then
        if [ -f ".env.example" ]; then
            print_status "Creating .env file from template..."
            cp .env.example .env
            
            # Generate secure passwords
            local postgres_pass=$(generate_password 20)
            local app_pass=$(generate_password 16)
            local pgadmin_pass=$(generate_password 12)
            
            # Update passwords in .env file
            sed -i "s/your_secure_postgres_password_here/$postgres_pass/g" .env
            sed -i "s/your_secure_app_password_here/$app_pass/g" .env
            sed -i "s/your_secure_pgadmin_password_here/$pgadmin_pass/g" .env
            
            print_status ".env file created with secure passwords"
            print_warning "Please review and customize the .env file as needed"
        else
            print_error ".env.example file not found"
            exit 1
        fi
    else
        print_status ".env file already exists"
    fi
}

# Function to set proper file permissions
set_file_permissions() {
    print_header "Setting File Permissions"
    
    # Secure .env file
    if [ -f ".env" ]; then
        chmod 600 .env
        print_status "Set .env file permissions to 600 (owner read/write only)"
    fi
    
    # Make scripts executable
    find scripts/ -name "*.sh" -exec chmod +x {} \; 2>/dev/null || true
    print_status "Made shell scripts executable"
    
    # Secure init scripts
    if [ -d "init-scripts" ]; then
        chmod 755 init-scripts/
        chmod 644 init-scripts/*.sql 2>/dev/null || true
        print_status "Set database init script permissions"
    fi
}

# Function to validate environment variables
validate_env_vars() {
    print_header "Environment Variables Validation"
    
    if [ ! -f ".env" ]; then
        print_error ".env file not found"
        return 1
    fi
    
    # Source the .env file
    set -a
    source .env
    set +a
    
    # Check required variables
    local required_vars=("POSTGRES_DB" "POSTGRES_USER" "POSTGRES_PASSWORD" "DB_USER" "DB_PASSWORD")
    local missing_vars=()
    
    for var in "${required_vars[@]}"; do
        if [ -z "${!var}" ]; then
            missing_vars+=("$var")
        fi
    done
    
    if [ ${#missing_vars[@]} -eq 0 ]; then
        print_status "All required environment variables are set"
    else
        print_error "Missing required environment variables: ${missing_vars[*]}"
        return 1
    fi
    
    # Check password strength
    local weak_passwords=()
    
    if [ ${#POSTGRES_PASSWORD} -lt 12 ]; then
        weak_passwords+=("POSTGRES_PASSWORD")
    fi
    
    if [ ${#DB_PASSWORD} -lt 12 ]; then
        weak_passwords+=("DB_PASSWORD")
    fi
    
    if [ ${#weak_passwords[@]} -eq 0 ]; then
        print_status "Password strength requirements met"
    else
        print_warning "Weak passwords detected: ${weak_passwords[*]} (should be at least 12 characters)"
    fi
}

# Function to check Docker security settings
check_docker_security() {
    print_header "Docker Security Check"
    
    # Check if Docker is running as non-root (where possible)
    if groups | grep -q docker; then
        print_status "User is in docker group"
    else
        print_warning "User is not in docker group - may need sudo for Docker commands"
    fi
    
    # Check Docker daemon configuration
    if docker info --format '{{.SecurityOptions}}' | grep -q "name=userns"; then
        print_status "Docker user namespace remapping is enabled"
    else
        print_warning "Docker user namespace remapping is not enabled"
    fi
    
    # Check for Docker Bench Security (if available)
    if command -v docker-bench-security >/dev/null 2>&1; then
        print_status "Docker Bench Security is available"
        print_status "Run 'docker-bench-security' for comprehensive security audit"
    else
        print_warning "Docker Bench Security not found - consider installing for security audits"
    fi
}

# Function to create security-focused docker-compose override
create_security_override() {
    print_header "Creating Security Override"
    
    cat > docker-compose.security.yml << 'EOF'
version: '3.8'

# Security-focused Docker Compose override
# Use with: docker-compose -f docker-compose.yml -f docker-compose.security.yml up

services:
  app:
    # Security enhancements
    read_only: true
    tmpfs:
      - /tmp:noexec,nosuid,size=100m
    cap_drop:
      - ALL
    cap_add:
      - NET_BIND_SERVICE
    security_opt:
      - no-new-privileges:true
    user: "1001:1001"
    
  postgres:
    # Database security enhancements
    read_only: true
    tmpfs:
      - /tmp:noexec,nosuid,size=100m
      - /var/run/postgresql:noexec,nosuid,size=100m
    cap_drop:
      - ALL
    cap_add:
      - SETUID
      - SETGID
      - DAC_OVERRIDE
    security_opt:
      - no-new-privileges:true
    command: >
      postgres
      -c shared_preload_libraries=pg_stat_statements
      -c log_statement=all
      -c log_min_duration_statement=0
      -c log_connections=on
      -c log_disconnections=on
      -c log_lock_waits=on
      -c log_temp_files=0
      
  pgadmin:
    # pgAdmin security enhancements
    read_only: true
    tmpfs:
      - /tmp:noexec,nosuid,size=100m
      - /var/lib/pgadmin/sessions:noexec,nosuid,size=100m
    cap_drop:
      - ALL
    security_opt:
      - no-new-privileges:true
EOF

    print_status "Created docker-compose.security.yml with enhanced security settings"
    print_warning "Note: Security override may require adjustments based on your specific needs"
}

# Function to setup log monitoring
setup_log_monitoring() {
    print_header "Log Monitoring Setup"
    
    # Create logs directory
    mkdir -p logs
    chmod 755 logs
    
    # Create log rotation configuration
    cat > logs/logrotate.conf << 'EOF'
/app/logs/*.log {
    daily
    missingok
    rotate 30
    compress
    delaycompress
    notifempty
    create 644 nodejs nodejs
    postrotate
        docker kill -s USR1 task-manager-app 2>/dev/null || true
    endscript
}
EOF

    print_status "Created log monitoring configuration"
}

# Function to run security audit
run_security_audit() {
    print_header "Security Audit"
    
    print_status "Checking file permissions..."
    find . -type f -name "*.env*" -exec ls -la {} \;
    
    print_status "Checking for sensitive files in git..."
    if [ -d ".git" ]; then
        git ls-files | grep -E "\.(env|key|pem|p12)$" || print_status "No sensitive files found in git"
    fi
    
    print_status "Checking Docker images for vulnerabilities..."
    if command -v trivy >/dev/null 2>&1; then
        trivy image node:18-alpine
        trivy image postgres:15-alpine
    else
        print_warning "Trivy not found - consider installing for vulnerability scanning"
    fi
}

# Main script logic
case "${1:-setup}" in
    setup)
        setup_env_file
        set_file_permissions
        validate_env_vars
        create_security_override
        setup_log_monitoring
        print_status "Security setup completed successfully"
        ;;
    validate)
        validate_env_vars
        ;;
    permissions)
        set_file_permissions
        ;;
    docker-check)
        check_docker_security
        ;;
    audit)
        run_security_audit
        ;;
    passwords)
        print_status "Generating secure passwords:"
        echo "PostgreSQL: $(generate_password 20)"
        echo "App User: $(generate_password 16)"
        echo "pgAdmin: $(generate_password 12)"
        ;;
    help|*)
        echo "Security Setup Script for Task Manager"
        echo ""
        echo "Usage: $0 {setup|validate|permissions|docker-check|audit|passwords|help}"
        echo ""
        echo "Commands:"
        echo "  setup        - Complete security setup (default)"
        echo "  validate     - Validate environment variables"
        echo "  permissions  - Set proper file permissions"
        echo "  docker-check - Check Docker security settings"
        echo "  audit        - Run security audit"
        echo "  passwords    - Generate secure passwords"
        echo "  help         - Show this help message"
        echo ""
        echo "Examples:"
        echo "  $0 setup"
        echo "  $0 validate"
        echo "  $0 audit"
        ;;
esac
