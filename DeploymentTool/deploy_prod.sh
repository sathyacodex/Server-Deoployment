#!/bin/bash

export LC_ALL=en_US.UTF-8
export LANG=en_US.UTF-8
export LANGUAGE=en_US.UTF-8

################################################################################
# deploy_prod.sh - Production Environment Deployment Script
################################################################################
# Usage:
#   ./deploy_prod.sh                    # Deploy all services (prompt for password)
#   ./deploy_prod.sh --vault-file       # Use password from file
#   ./deploy_prod.sh mqtt               # Deploy only MQTT
#   ./deploy_prod.sh backend frontend   # Deploy specific services
#   ./deploy_prod.sh --check            # Dry run
#   ./deploy_prod.sh --env-only         # Update only env files
################################################################################

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
MAGENTA='\033[0;35m'
NC='\033[0m' # No Color

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INVENTORY="inventory/prod.ini"
PLAYBOOK="deploy.yml"
ENVIRONMENT="production"
VAULT_PASSWORD_FILE=".vault_password"

# Banner
echo -e "${RED}╔════════════════════════════════╗${NC}"
echo -e "${RED}║  PRODUCTION DEPLOYMENT         ║${NC}"
echo -e "${RED}║  ⚠️  USE WITH CAUTION ⚠️       ║${NC}"
echo -e "${RED}╚════════════════════════════════╝${NC}"
echo ""

# Check if ansible-playbook is installed
if ! command -v ansible-playbook &> /dev/null; then
    echo -e "${RED}Error: ansible-playbook not found!${NC}"
    echo "Please install Ansible first:"
    echo "  Ubuntu/Debian: sudo apt install ansible"
    echo "  macOS: brew install ansible"
    exit 1
fi

# Check if inventory file exists
if [ ! -f "$SCRIPT_DIR/$INVENTORY" ]; then
    echo -e "${RED}Error: Inventory file not found: $INVENTORY${NC}"
    exit 1
fi

# Parse arguments
TAGS=""
CHECK_MODE=""
ENV_ONLY=false
SKIP_CONFIRMATION=false
VERBOSE=""
USE_VAULT_FILE=false
VAULT_PASSWORD_ARG=""
FORCE_PROD=false

while [[ $# -gt 0 ]]; do
    case $1 in
        --check|--dry-run)
            CHECK_MODE="--check --diff"
            echo -e "${YELLOW}Running in DRY RUN mode (no changes will be made)${NC}"
            shift
            ;;
        --env-only)
            ENV_ONLY=true
            TAGS="env_files"
            shift
            ;;
        --vault-file)
            USE_VAULT_FILE=true
            shift
            ;;
        -y|--yes)
            SKIP_CONFIRMATION=true
            shift
            ;;
        --force)
            FORCE_PROD=true
            shift
            ;;
        -v|--verbose)
            VERBOSE="-vv"
            shift
            ;;
        -vv|--very-verbose)
            VERBOSE="-vvv"
            shift
            ;;
        --help|-h)
            echo "Usage: $0 [OPTIONS] [SERVICES...]"
            echo ""
            echo -e "${RED}⚠️  WARNING: This script deploys to PRODUCTION ⚠️${NC}"
            echo ""
            echo "Options:"
            echo "  --check, --dry-run    Preview changes without applying"
            echo "  --env-only            Update only environment files"
            echo "  --vault-file          Use password from $VAULT_PASSWORD_FILE"
            echo "  -y, --yes             Skip confirmation prompt"
            echo "  --force               Skip all safety checks (dangerous!)"
            echo "  -v, --verbose         Verbose output"
            echo "  -vv, --very-verbose   Very verbose output"
            echo "  -h, --help            Show this help message"
            echo ""
            echo "Vault Password Options:"
            echo "  No flag               Prompt for password interactively"
            echo "  --vault-file          Read password from $VAULT_PASSWORD_FILE"
            echo ""
            echo "Services:"
            echo "  backend               Backend API service"
            echo "  mqtt                  MQTT service"
            echo "  frontend              Frontend React application"
            echo "  nginx                 Nginx web server"
            echo "  loki                  Loki logging service"
            echo "  microservices         All microservices"
            echo "  bluepillar            BluePillar services"
            echo "  teltonika             Teltonika sync service"
            echo "  victron               Victron sync service"
            echo "  maintenance           Maintenance service"
            echo "  bch                   BC Hydro scraper"
            echo ""
            echo "Examples:"
            echo "  $0 --check                     # Safe dry run"
            echo "  $0 --vault-file --check        # Dry run with password file"
            echo "  $0 mqtt                        # Deploy only MQTT (requires confirmation)"
            echo "  $0 backend frontend -y         # Deploy backend and frontend (skip prompt)"
            echo "  $0 --env-only                  # Update only env files"
            echo "  $0 microservices               # Deploy all microservices"
            echo ""
            echo -e "${YELLOW}SAFETY TIPS:${NC}"
            echo "  1. Always run with --check first"
            echo "  2. Deploy during maintenance windows"
            echo "  3. Have rollback plan ready"
            echo "  4. Monitor logs after deployment"
            exit 0
            ;;
        *)
            # Assume it's a service tag
            if [ -z "$TAGS" ]; then
                TAGS="$1"
            else
                TAGS="$TAGS,$1"
            fi
            shift
            ;;
    esac
done

# Determine vault password method
if [ "$USE_VAULT_FILE" = true ]; then
    # Check if vault password file exists
    if [ ! -f "$SCRIPT_DIR/$VAULT_PASSWORD_FILE" ]; then
        echo -e "${RED}Error: Vault password file not found: $VAULT_PASSWORD_FILE${NC}"
        echo ""
        echo "To create a vault password file:"
        echo "  echo 'your_vault_password' > $VAULT_PASSWORD_FILE"
        echo "  chmod 600 $VAULT_PASSWORD_FILE"
        echo "  # Add to .gitignore to prevent committing"
        exit 1
    fi

    # Verify file permissions
    PERMS=$(stat -f "%OLp" "$SCRIPT_DIR/$VAULT_PASSWORD_FILE" 2>/dev/null || stat -c "%a" "$SCRIPT_DIR/$VAULT_PASSWORD_FILE" 2>/dev/null)
    if [ "$PERMS" != "600" ]; then
        echo -e "${YELLOW}Warning: Vault password file has insecure permissions${NC}"
        echo "Fixing permissions..."
        chmod 600 "$SCRIPT_DIR/$VAULT_PASSWORD_FILE"
    fi

    VAULT_PASSWORD_ARG="--vault-password-file $VAULT_PASSWORD_FILE"
    echo -e "${GREEN}Using vault password from file:${NC} $VAULT_PASSWORD_FILE"
else
    VAULT_PASSWORD_ARG="--ask-vault-pass"
    echo -e "${GREEN}Vault password:${NC} Will prompt interactively"
fi

# Build ansible command
ANSIBLE_CMD="ansible-playbook -i $INVENTORY $PLAYBOOK --limit prod_server"

# Add tags if specified
if [ -n "$TAGS" ]; then
    ANSIBLE_CMD="$ANSIBLE_CMD --tags $TAGS"
    echo -e "${MAGENTA}Deploying services:${NC} $TAGS"
else
    echo -e "${MAGENTA}Deploying:${NC} All services"
fi

# Add check mode if specified
if [ -n "$CHECK_MODE" ]; then
    ANSIBLE_CMD="$ANSIBLE_CMD $CHECK_MODE"
fi

# Add verbose flag
if [ -n "$VERBOSE" ]; then
    ANSIBLE_CMD="$ANSIBLE_CMD $VERBOSE"
fi

# Add vault password method
ANSIBLE_CMD="$ANSIBLE_CMD $VAULT_PASSWORD_ARG"

# Display command
echo ""
echo -e "${BLUE}Command to execute:${NC}"
echo "$ANSIBLE_CMD"
echo ""

# Production safety checks (unless forced or in check mode)
if [ "$FORCE_PROD" = false ] && [ -z "$CHECK_MODE" ]; then
    echo -e "${RED}═══════════════════════════════════════════════════════${NC}"
    echo -e "${RED}  PRODUCTION DEPLOYMENT SAFETY CHECKLIST${NC}"
    echo -e "${RED}═══════════════════════════════════════════════════════${NC}"
    echo ""
    echo "Before proceeding, confirm you have:"
    echo ""
    echo "  ✓ Run a dry run with --check flag"
    echo "  ✓ Notified team about deployment"
    echo "  ✓ Checked current system status"
    echo "  ✓ Have rollback plan ready"
    echo "  ✓ Scheduled during maintenance window"
    echo "  ✓ Backed up critical data"
    echo ""
    echo -e "${RED}═══════════════════════════════════════════════════════${NC}"
    echo ""


    if [ "$SKIP_CONFIRMATION" = false ]; then
        echo ""
        echo -e "${RED}Are you absolutely sure? (yes/no):${NC}"
        read -r confirm2
        if [[ ! "$confirm2" =~ ^([yY][eE][sS]|[yY])$ ]]; then
            echo -e "${YELLOW}Deployment cancelled${NC}"
            exit 0
        fi
    fi

    echo ""
    echo -e "${GREEN}Safety checks passed. Proceeding with deployment...${NC}"

elif [ -z "$CHECK_MODE" ]; then
    # Force mode warning
    echo -e "${RED}⚠️  FORCE MODE ENABLED - SKIPPING SAFETY CHECKS${NC}"
    sleep 2
fi

# Execute deployment
echo ""
echo -e "${GREEN}═══════════════════════════════════════════════════════${NC}"
echo -e "${GREEN}  Starting PRODUCTION deployment...${NC}"
echo -e "${GREEN}═══════════════════════════════════════════════════════${NC}"
echo ""

# Log deployment start
DEPLOY_LOG="deployments.log"
echo "[$(date '+%Y-%m-%d %H:%M:%S')] PRODUCTION deployment started by $USER" >> "$DEPLOY_LOG"
if [ -n "$TAGS" ]; then
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] Services: $TAGS" >> "$DEPLOY_LOG"
else
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] Services: ALL" >> "$DEPLOY_LOG"
fi

# Run ansible-playbook
if eval "$ANSIBLE_CMD"; then
    echo ""
    echo -e "${GREEN}═══════════════════════════════════════════════════════${NC}"
    echo -e "${GREEN}  ✓ PRODUCTION Deployment completed successfully!${NC}"
    echo -e "${GREEN}═══════════════════════════════════════════════════════${NC}"

    # Log successful deployment
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] Deployment SUCCEEDED" >> "$DEPLOY_LOG"

    # Show running containers (if not check mode)
    if [ -z "$CHECK_MODE" ]; then
        echo ""
        echo -e "${BLUE}Checking services status on PRODUCTION...${NC}"
        echo ""
        ssh eboost-prod "docker ps --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}'" || true

        echo ""
        echo -e "${YELLOW}POST-DEPLOYMENT CHECKLIST:${NC}"
        echo "  □ Check application logs"
        echo "  □ Verify service health endpoints"
        echo "  □ Monitor error rates"
        echo "  □ Test critical user flows"
        echo "  □ Notify team of completion"
        echo ""
        echo -e "${GREEN}Monitoring commands:${NC}"
        echo "  ssh eboost-prod 'docker logs -f <container_name>'"
        echo "  ssh eboost-prod 'docker stats'"
        echo ""
    fi

    exit 0
else
    echo ""
    echo -e "${RED}═══════════════════════════════════════════════════════${NC}"
    echo -e "${RED}  ✗ PRODUCTION Deployment FAILED!${NC}"
    echo -e "${RED}═══════════════════════════════════════════════════════${NC}"
    echo ""
    echo -e "${RED}IMMEDIATE ACTIONS REQUIRED:${NC}"
    echo "  1. Check error messages above"
    echo "  2. Verify service status on production"
    echo "  3. Consider rollback if services are down"
    echo "  4. Notify team immediately"
    echo ""

    # Log failed deployment
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] Deployment FAILED" >> "$DEPLOY_LOG"

    exit 1
fi