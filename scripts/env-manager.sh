#!/bin/bash

# Environment variable management script
# Provides secure handling of environment variables for different environments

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

# Function to create environment-specific files
create_env_files() {
    local env_type=$1
    
    case $env_type in
        development)
            cat > .env.development << 'EOF'
# Development Environment Configuration
NODE_ENV=development
APP_PORT=3000

# Database Configuration (Development)
POSTGRES_DB=taskdb_dev
POSTGRES_USER=postgres
POSTGRES_PASSWORD=dev_postgres_pass

DB_USER=appuser
DB_PASSWORD=dev_app_pass

# pgAdmin Configuration
PGADMIN_EMAIL=dev@taskmanager.local
PGADMIN_PASSWORD=dev_admin_pass
PGADMIN_PORT=8080

# Development Settings
LOG_LEVEL=debug
ENABLE_REQUEST_LOGGING=true

# Development Features
ENABLE_DEBUG_ROUTES=true
ENABLE_MOCK_DATA=true
EOF
            print_status "Created .env.development"
            ;;
            
        staging)
            cat > .env.staging << 'EOF'
# Staging Environment Configuration
NODE_ENV=staging
APP_PORT=3000

# Database Configuration (Staging)
POSTGRES_DB=taskdb_staging
POSTGRES_USER=postgres
POSTGRES_PASSWORD=CHANGE_ME_STAGING_POSTGRES

DB_USER=appuser
DB_PASSWORD=CHANGE_ME_STAGING_APP

# pgAdmin Configuration
PGADMIN_EMAIL=staging@taskmanager.local
PGADMIN_PASSWORD=CHANGE_ME_STAGING_ADMIN
PGADMIN_PORT=8080

# Staging Settings
LOG_LEVEL=info
ENABLE_REQUEST_LOGGING=true

# Staging Features
ENABLE_DEBUG_ROUTES=false
ENABLE_MOCK_DATA=false
EOF
            print_status "Created .env.staging"
            print_warning "Please update passwords in .env.staging"
            ;;
            
        production)
            cat > .env.production << 'EOF'
# Production Environment Configuration
NODE_ENV=production
APP_PORT=3000

# Database Configuration (Production)
POSTGRES_DB=taskdb
POSTGRES_USER=postgres
POSTGRES_PASSWORD=CHANGE_ME_PRODUCTION_POSTGRES

DB_USER=appuser
DB_PASSWORD=CHANGE_ME_PRODUCTION_APP

# Production Settings
LOG_LEVEL=warn
ENABLE_REQUEST_LOGGING=false

# Security Settings
ENABLE_DEBUG_ROUTES=false
ENABLE_MOCK_DATA=false

# Monitoring
ENABLE_HEALTH_CHECKS=true
HEALTH_CHECK_INTERVAL=30
EOF
            print_status "Created .env.production"
            print_warning "Please update passwords in .env.production"
            ;;
            
        *)
            print_error "Unknown environment type: $env_type"
            print_status "Available types: development, staging, production"
            exit 1
            ;;
    esac
}

# Function to switch between environments
switch_env() {
    local env_type=$1
    local env_file=".env.$env_type"
    
    if [ ! -f "$env_file" ]; then
        print_error "Environment file $env_file not found"
        print_status "Create it first with: $0 create $env_type"
        exit 1
    fi
    
    # Backup current .env if it exists
    if [ -f ".env" ]; then
        cp .env .env.backup
        print_status "Backed up current .env to .env.backup"
    fi
    
    # Copy environment-specific file to .env
    cp "$env_file" .env
    print_status "Switched to $env_type environment"
    
    # Show current environment
    echo ""
    print_header "Current Environment Settings"
    grep -E "^(NODE_ENV|POSTGRES_DB|LOG_LEVEL)" .env || true
}

# Function to validate environment file
validate_env() {
    local env_file=${1:-.env}
    
    if [ ! -f "$env_file" ]; then
        print_error "Environment file $env_file not found"
        exit 1
    fi
    
    print_header "Validating $env_file"
    
    # Source the environment file
    set -a
    source "$env_file"
    set +a
    
    # Required variables
    local required_vars=("NODE_ENV" "POSTGRES_DB" "POSTGRES_USER" "POSTGRES_PASSWORD" "DB_USER" "DB_PASSWORD")
    local missing_vars=()
    local placeholder_vars=()
    
    for var in "${required_vars[@]}"; do
        if [ -z "${!var}" ]; then
            missing_vars+=("$var")
        elif [[ "${!var}" == *"CHANGE_ME"* ]]; then
            placeholder_vars+=("$var")
        fi
    done
    
    # Report results
    if [ ${#missing_vars[@]} -eq 0 ]; then
        print_status "All required variables are present"
    else
        print_error "Missing variables: ${missing_vars[*]}"
    fi
    
    if [ ${#placeholder_vars[@]} -eq 0 ]; then
        print_status "No placeholder values found"
    else
        print_warning "Placeholder values need updating: ${placeholder_vars[*]}"
    fi
    
    # Environment-specific validations
    case "$NODE_ENV" in
        production)
            if [ "$LOG_LEVEL" = "debug" ]; then
                print_warning "Debug logging enabled in production"
            fi
            if [ "$ENABLE_DEBUG_ROUTES" = "true" ]; then
                print_warning "Debug routes enabled in production"
            fi
            ;;
        development)
            if [ "$LOG_LEVEL" != "debug" ]; then
                print_warning "Debug logging not enabled in development"
            fi
            ;;
    esac
}

# Function to encrypt environment file
encrypt_env() {
    local env_file=${1:-.env}
    local output_file="$env_file.enc"
    
    if [ ! -f "$env_file" ]; then
        print_error "Environment file $env_file not found"
        exit 1
    fi
    
    if ! command -v gpg >/dev/null 2>&1; then
        print_error "GPG not found. Please install GPG for encryption."
        exit 1
    fi
    
    print_status "Encrypting $env_file..."
    gpg --symmetric --cipher-algo AES256 --output "$output_file" "$env_file"
    print_status "Encrypted file saved as $output_file"
    print_warning "Store the passphrase securely!"
}

# Function to decrypt environment file
decrypt_env() {
    local encrypted_file=${1:-.env.enc}
    local output_file="${encrypted_file%.enc}"
    
    if [ ! -f "$encrypted_file" ]; then
        print_error "Encrypted file $encrypted_file not found"
        exit 1
    fi
    
    if ! command -v gpg >/dev/null 2>&1; then
        print_error "GPG not found. Please install GPG for decryption."
        exit 1
    fi
    
    print_status "Decrypting $encrypted_file..."
    gpg --decrypt --output "$output_file" "$encrypted_file"
    print_status "Decrypted file saved as $output_file"
    
    # Set secure permissions
    chmod 600 "$output_file"
}

# Function to show environment comparison
compare_envs() {
    print_header "Environment Comparison"
    
    local envs=("development" "staging" "production")
    
    for env in "${envs[@]}"; do
        local env_file=".env.$env"
        if [ -f "$env_file" ]; then
            echo ""
            print_status "$env environment:"
            grep -E "^(NODE_ENV|POSTGRES_DB|LOG_LEVEL|APP_PORT)" "$env_file" | sed 's/^/  /' || true
        fi
    done
}

# Function to generate secure passwords for environment
generate_env_passwords() {
    local env_type=${1:-production}
    
    print_header "Generating Passwords for $env_type"
    
    echo "POSTGRES_PASSWORD=$(openssl rand -base64 20 | tr -d "=+/" | cut -c1-20)"
    echo "DB_PASSWORD=$(openssl rand -base64 16 | tr -d "=+/" | cut -c1-16)"
    echo "PGADMIN_PASSWORD=$(openssl rand -base64 12 | tr -d "=+/" | cut -c1-12)"
    
    print_warning "Copy these passwords to your .env.$env_type file"
}

# Main script logic
case "${1:-help}" in
    create)
        create_env_files "$2"
        ;;
    switch)
        switch_env "$2"
        ;;
    validate)
        validate_env "$2"
        ;;
    encrypt)
        encrypt_env "$2"
        ;;
    decrypt)
        decrypt_env "$2"
        ;;
    compare)
        compare_envs
        ;;
    passwords)
        generate_env_passwords "$2"
        ;;
    help|*)
        echo "Environment Manager for Task Manager"
        echo ""
        echo "Usage: $0 {create|switch|validate|encrypt|decrypt|compare|passwords|help}"
        echo ""
        echo "Commands:"
        echo "  create <env>     - Create environment file (development|staging|production)"
        echo "  switch <env>     - Switch to environment (development|staging|production)"
        echo "  validate [file]  - Validate environment file (default: .env)"
        echo "  encrypt [file]   - Encrypt environment file with GPG"
        echo "  decrypt [file]   - Decrypt environment file with GPG"
        echo "  compare          - Compare all environment files"
        echo "  passwords [env]  - Generate secure passwords for environment"
        echo "  help             - Show this help message"
        echo ""
        echo "Examples:"
        echo "  $0 create development"
        echo "  $0 switch production"
        echo "  $0 validate .env.staging"
        echo "  $0 passwords production"
        ;;
esac
