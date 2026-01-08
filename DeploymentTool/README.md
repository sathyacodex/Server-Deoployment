# Ansible Deployment - Complete Reference Guide

## 📋 Table of Contents
1. [Prerequisites](#prerequisites)
2. [Initial Setup](#initial-setup)
3. [Vault Password Management](#vault-password-management)
4. [File Structure](#file-structure)
5. [Deployment Scripts](#deployment-scripts)
6. [Direct Commands](#direct-commands)
7. [Service Tags](#service-tags)
8. [Common Workflows](#common-workflows)
9. [Troubleshooting](#troubleshooting)

---

## Prerequisites

### Required Access
- ✅ SSH access to servers (`eboost_dev` and `eboost-prod`)
- ✅ Ansible vault password (get from team lead)
- ✅ Git access to all service repositories
- ✅ Python 3.8+ installed
- ✅ Ansible installed

### Verify Setup
```bash
# Check Python version
python3 --version  # Should be 3.8+

# Check Ansible installation
ansible --version

# Test SSH connections
ssh eboost_dev
ssh eboost-prod

# Verify project structure
cd ~/PycharmProjects/eboost/ansible
ls -la
```

---

## Initial Setup

### 1. Install Ansible

```bash
# Create virtual environment
python3 -m venv env

# Activate virtual environment
source env/bin/activate  # Linux/Mac
# or
.\env\Scripts\activate   # Windows

# Install from requirements.txt
pip install -r requirements.txt

# Verify installation
ansible --version
```

### 2. Create Vault Password File

**Option A: Manual Creation**
```bash
# Create password file
echo "your_vault_password_here" > .vault_password

# Set strict permissions (IMPORTANT!)
chmod 600 .vault_password

# Verify permissions
ls -la .vault_password
# Should show: -rw------- (600)
```

**Option B: User Home Directory (Shared across projects)**
```bash
# Create in home directory
echo "your_vault_password_here" > ~/.ansible_vault_pass.txt
chmod 600 ~/.ansible_vault_pass.txt
```

### 3. Add to .gitignore

```bash
# Ensure .vault_password is in .gitignore
cat .gitignore | grep vault

# If not present, add it:
echo ".vault_password" >> .gitignore
echo "**/.vault_password" >> .gitignore
echo "*.vault_password*" >> .gitignore

# Verify it won't be committed
git status
# .vault_password should NOT appear
```

### 4. Make Scripts Executable

```bash
chmod +x deploy_dev.sh deploy_prod.sh
```

---

## Vault Password Management

### Create New Vault Password File

```bash
# Method 1: Echo command
echo "SecurePassword123" > .vault_password
chmod 600 .vault_password

# Method 2: Interactive input (more secure - password not in history)
read -s vault_pass
echo $vault_pass > .vault_password
unset vault_pass
chmod 600 .vault_password

# Method 3: Generate random password
openssl rand -base64 32 > .vault_password
chmod 600 .vault_password
cat .vault_password  # Save this password securely!
```

### Encrypt Secrets Files

```bash
# Encrypt dev secrets
ansible-vault encrypt vars/dev_secrets.yml --vault-password-file .vault_password

# Encrypt prod secrets
ansible-vault encrypt vars/prod_secrets.yml --vault-password-file .vault_password

# OR encrypt with password prompt (no file)
ansible-vault encrypt vars/dev_secrets.yml --ask-vault-pass

# Verify encryption
file vars/dev_secrets.yml
# Output: vars/dev_secrets.yml: ASCII text
```

### Decrypt Secrets Files

```bash
# Decrypt dev secrets (temporary - for editing)
ansible-vault decrypt vars/dev_secrets.yml --vault-password-file .vault_password

# OR with password prompt
ansible-vault decrypt vars/dev_secrets.yml --ask-vault-pass

# ⚠️ IMPORTANT: Re-encrypt before committing!
ansible-vault encrypt vars/dev_secrets.yml --vault-password-file .vault_password
```

### View Secrets (Without Decrypting)

```bash
# View with password file
ansible-vault view vars/dev_secrets.yml --vault-password-file .vault_password

# View with password prompt
ansible-vault view vars/dev_secrets.yml --ask-vault-pass

# View prod secrets
ansible-vault view vars/prod_secrets.yml --vault-password-file .vault_password
```

### Edit Secrets (Recommended Method)

```bash
# Edit dev secrets (opens in default editor)
ansible-vault edit vars/dev_secrets.yml --vault-password-file .vault_password

# Edit prod secrets
ansible-vault edit vars/prod_secrets.yml --vault-password-file .vault_password

# Specify editor
EDITOR=nano ansible-vault edit vars/dev_secrets.yml --vault-password-file .vault_password
EDITOR=vim ansible-vault edit vars/dev_secrets.yml --vault-password-file .vault_password

# OR with password prompt
ansible-vault edit vars/dev_secrets.yml --ask-vault-pass
```

### Change Vault Password (Rekey)

```bash
# Method 1: Using password files
# Create new password file first
echo "NewSecurePassword456" > .vault_password_new
chmod 600 .vault_password_new

# Rekey with both files
ansible-vault rekey vars/dev_secrets.yml \
  --vault-password-file .vault_password \
  --new-vault-password-file .vault_password_new

# Replace old password file
mv .vault_password_new .vault_password

# Method 2: Interactive prompts
ansible-vault rekey vars/dev_secrets.yml --ask-vault-pass

# Rekey all files at once
ansible-vault rekey vars/dev_secrets.yml vars/prod_secrets.yml \
  --vault-password-file .vault_password \
  --new-vault-password-file .vault_password_new
```

### Check If File Is Encrypted

```bash
# Check file type
file vars/dev_secrets.yml

# Encrypted: ASCII text (contains $ANSIBLE_VAULT)
# Not encrypted: YAML text or similar

# View first line
head -n 1 vars/dev_secrets.yml
# Encrypted starts with: $ANSIBLE_VAULT;1.1;AES256
```

### Vault Password File Locations

```bash
# Project-specific (recommended for team projects)
./ansible/.vault_password

# User-specific (for multiple projects)
~/.ansible_vault_pass.txt

# Custom location
/path/to/secure/location/vault_pass.txt

# Set default in ansible.cfg
echo "vault_password_file = .vault_password" >> ansible.cfg
```

---

## File Structure

```
ansible/
├── env/                          # Python virtual env (not in Git)
├── .vault_password               # Vault password (not in Git)
├── requirements.txt              # Python dependencies
├── deploy.yml                    # Main playbook
├── deploy_dev.sh                 # Dev deployment script
├── deploy_prod.sh                # Prod deployment script
├── ansible.cfg                   # Ansible configuration (optional)
├── deployments.log               # Deployment history
├── inventory/
│   ├── dev                       # Dev server configuration
│   └── prod                      # Prod server configuration
├── templates/
│   ├── mqtt.env.j2               # MQTT env template
│   ├── backend.env.j2            # Backend env template
│   ├── frontend.env.j2           # Frontend env template
│   └── microservices/            # Microservices env templates
│       ├── bluepillar_raw.env.j2
│       ├── bluepillar_async.env.j2
│       ├── bluepillar_threaded.env.j2
│       ├── teltonika_sync.env.j2
│       ├── victron_sync.env.j2
│       ├── maintenance.env.j2
│       └── bch_fuel_scrapper.env.j2
└── vars/
    ├── dev_secrets.yml           # Dev secrets (encrypted)
    └── prod_secrets.yml          # Prod secrets (encrypted)
```

---

## Deployment Scripts

### Development Script (`deploy_dev.sh`)

#### Full Deployment

```bash
# Deploy all services (prompt for password)
./deploy_dev.sh

# Deploy with password file (no prompt)
./deploy_dev.sh --vault-file

# Deploy with verbose output
./deploy_dev.sh --vault-file -v

# Skip confirmation prompt
./deploy_dev.sh --vault-file -y

# Very verbose (debug mode)
./deploy_dev.sh --vault-file -vv
```

#### Specific Services

```bash
# Deploy only MQTT
./deploy_dev.sh --vault-file mqtt

# Deploy backend and frontend
./deploy_dev.sh --vault-file backend frontend

# Deploy all microservices
./deploy_dev.sh --vault-file microservices

# Deploy specific microservice
./deploy_dev.sh --vault-file teltonika
./deploy_dev.sh --vault-file bluepillar
./deploy_dev.sh --vault-file victron
./deploy_dev.sh --vault-file maintenance
./deploy_dev.sh --vault-file bch
```

#### Configuration Only

```bash
# Update all .env files (no restart)
./deploy_dev.sh --vault-file --env-only

# Update specific service env
./deploy_dev.sh --vault-file mqtt --env-only
./deploy_dev.sh --vault-file backend --env-only
```

#### Dry Run

```bash
# Preview all changes
./deploy_dev.sh --vault-file --check

# Preview specific service
./deploy_dev.sh --vault-file mqtt --check

# Preview with diff (shows exact changes)
./deploy_dev.sh --vault-file --check -v

# Preview env changes only
./deploy_dev.sh --vault-file --env-only --check
```

---

### Production Script (`deploy_prod.sh`)

⚠️ **IMPORTANT:** Production deployments require double confirmation

#### Full Deployment

```bash
# ALWAYS preview first! (with password file)
./deploy_prod.sh --vault-file --check

# ALWAYS preview first! (with password prompt)
./deploy_prod.sh --check

# Then deploy (will ask for confirmation)
./deploy_prod.sh --vault-file

# Skip second confirmation (still requires typing 'PRODUCTION')
./deploy_prod.sh --vault-file -y
```

#### Specific Services

```bash
# Deploy only MQTT
./deploy_prod.sh --vault-file mqtt --check  # Preview first!
./deploy_prod.sh --vault-file mqtt          # Then deploy

# Deploy multiple services
./deploy_prod.sh --vault-file backend frontend --check
./deploy_prod.sh --vault-file backend frontend

# Deploy microservices
./deploy_prod.sh --vault-file microservices --check
./deploy_prod.sh --vault-file microservices
```

#### Configuration Only

```bash
# Update env files only (fast!)
./deploy_prod.sh --vault-file --env-only --check
./deploy_prod.sh --vault-file --env-only

# Update specific service
./deploy_prod.sh --vault-file mqtt --env-only
```

#### Emergency Deployment

```bash
# Skip all safety checks (use only in emergency!)
./deploy_prod.sh --vault-file --force -y

# Still requires vault password
```

#### Safety Features
- ✅ Requires double confirmation (type "PRODUCTION" + yes/no)
- ✅ Shows safety checklist before deployment
- ✅ Automatic deployment logging to `deployments.log`
- ✅ Service status check after deployment
- ✅ Post-deployment checklist reminder

---

## Direct Commands

### Full Ansible Commands

#### Development - With Password File

```bash
# Full deployment
ansible-playbook -i inventory/dev deploy.yml \
  --limit dev_server \
  --vault-password-file .vault_password

# Specific service
ansible-playbook -i inventory/dev deploy.yml \
  --limit dev_server \
  --tags mqtt \
  --vault-password-file .vault_password

# Dry run
ansible-playbook -i inventory/dev deploy.yml \
  --limit dev_server \
  --check --diff \
  --vault-password-file .vault_password

# Update env files only
ansible-playbook -i inventory/dev deploy.yml \
  --limit dev_server \
  --tags env_files \
  --vault-password-file .vault_password

# Verbose mode
ansible-playbook -i inventory/dev deploy.yml \
  --limit dev_server \
  --vault-password-file .vault_password \
  -vv
```

#### Development - With Password Prompt

```bash
# Full deployment
ansible-playbook -i inventory/dev deploy.yml \
  --limit dev_server \
  --ask-vault-pass

# Specific service
ansible-playbook -i inventory/dev deploy.yml \
  --limit dev_server \
  --tags mqtt \
  --ask-vault-pass

# Dry run
ansible-playbook -i inventory/dev deploy.yml \
  --limit dev_server \
  --check --diff \
  --ask-vault-pass
```

#### Production - With Password File

```bash
# ALWAYS dry run first!
ansible-playbook -i inventory/prod deploy.yml \
  --limit prod_server \
  --check --diff \
  --vault-password-file .vault_password

# Full deployment
ansible-playbook -i inventory/prod deploy.yml \
  --limit prod_server \
  --vault-password-file .vault_password

# Specific service
ansible-playbook -i inventory/prod deploy.yml \
  --limit prod_server \
  --tags mqtt \
  --vault-password-file .vault_password

# Env files only
ansible-playbook -i inventory/prod deploy.yml \
  --limit prod_server \
  --tags env_files \
  --vault-password-file .vault_password
```

#### Production - With Password Prompt

```bash
# Dry run (ALWAYS DO THIS FIRST!)
ansible-playbook -i inventory/prod deploy.yml \
  --limit prod_server \
  --check --diff \
  --ask-vault-pass

# Full deployment
ansible-playbook -i inventory/prod deploy.yml \
  --limit prod_server \
  --ask-vault-pass

# Specific service
ansible-playbook -i inventory/prod deploy.yml \
  --limit prod_server \
  --tags mqtt \
  --ask-vault-pass
```

### Using Custom Vault Password File Location

```bash
# Use vault file from home directory
ansible-playbook -i inventory/dev deploy.yml \
  --limit dev_server \
  --vault-password-file ~/.ansible_vault_pass.txt

# Use vault file from custom location
ansible-playbook -i inventory/dev deploy.yml \
  --limit dev_server \
  --vault-password-file /path/to/vault_pass.txt
```

### Test Connectivity

```bash
# Test dev server (with password file)
ansible -i inventory/dev dev_server -m ping \
  --vault-password-file .vault_password

# Test prod server (with password prompt)
ansible -i inventory/prod prod_server -m ping \
  --ask-vault-pass

# Test all servers
ansible -i inventory/dev,inventory/prod all -m ping \
  --vault-password-file .vault_password
```

---

## Service Tags

### Main Services
| Tag | Service | Description |
|-----|---------|-------------|
| `mqtt` | MQTT Service | Data collection service |
| `backend` | Backend API | Django API server |
| `frontend` | Frontend React | Web application |
| `nginx` | Nginx | Web server (auto-restarts with frontend) |
| `loki` | Loki Logging | Log aggregation service |

### Microservices
| Tag | Service | Description |
|-----|---------|-------------|
| `microservices` | All microservices | Deploys all 7 microservices |
| `bluepillar` | BluePillar (3 services) | raw, async, threaded |
| `teltonika` | Teltonika Sync | Device sync service |
| `victron` | Victron Sync | Energy data sync |
| `maintenance` | Maintenance Service | Automated maintenance tasks |
| `bch` | BC Hydro Scraper | Fuel data scraper |

### Individual BluePillar Services
| Tag | Service | Description |
|-----|---------|-------------|
| `bluepillar_raw` | BluePillar Raw | Raw data sync |
| `bluepillar_async` | BluePillar Async | Async data sync |
| `bluepillar_threaded` | BluePillar Threaded | Threaded data sync |

### Operation Tags
| Tag | Purpose | Use Case |
|-----|---------|----------|
| `env_files` | Deploy only .env files | Quick config updates |
| `git` | Git operations only | Pull latest code |
| `always` | Always runs | Status checks, logs |

---

## Common Workflows

### Daily Development

```bash
# 1. Quick service update (with password file)
./deploy_dev.sh --vault-file mqtt

# 2. Update multiple services
./deploy_dev.sh --vault-file backend frontend

# 3. Config change only (fast)
./deploy_dev.sh --vault-file --env-only

# 4. Full deployment
./deploy_dev.sh --vault-file
```

### Production Release

```bash
# Step 1: Test on dev first
./deploy_dev.sh --vault-file

# Step 2: Preview prod changes (DRY RUN - REQUIRED!)
./deploy_prod.sh --vault-file --check

# Step 3: Deploy to prod (requires confirmation)
./deploy_prod.sh --vault-file

# Step 4: Verify services
ssh eboost-prod "docker ps"

# Step 5: Check logs
ssh eboost-prod "docker logs mqtt_container --tail 50"
```

### Emergency Hotfix

```bash
# Step 1: Test on dev (quick)
./deploy_dev.sh --vault-file mqtt -y

# Step 2: Preview on prod
./deploy_prod.sh --vault-file mqtt --check

# Step 3: Deploy to prod (after verification)
./deploy_prod.sh --vault-file mqtt -y
```

### Token/Secret Rotation

```bash
# 1. Edit secrets (opens in default editor)
ansible-vault edit vars/prod_secrets.yml --vault-password-file .vault_password

# 2. Preview changes
./deploy_prod.sh --vault-file --env-only --check

# 3. Deploy new config (fast - no code rebuild)
./deploy_prod.sh --vault-file --env-only

# 4. Verify service restarted with new config
ssh eboost-prod "docker logs mqtt_container --tail 20"
```

### Update Environment Variables

```bash
# Development
# 1. Edit dev secrets
ansible-vault edit vars/dev_secrets.yml --vault-password-file .vault_password

# 2. Deploy env files only
./deploy_dev.sh --vault-file --env-only

# Production
# 1. Edit prod secrets
ansible-vault edit vars/prod_secrets.yml --vault-password-file .vault_password

# 2. Preview
./deploy_prod.sh --vault-file --env-only --check

# 3. Deploy
./deploy_prod.sh --vault-file --env-only
```

### Deploy All Microservices

```bash
# Development - all at once
./deploy_dev.sh --vault-file microservices

# Production - preview first
./deploy_prod.sh --vault-file microservices --check
./deploy_prod.sh --vault-file microservices

# Or deploy individually
./deploy_prod.sh --vault-file bluepillar --check
./deploy_prod.sh --vault-file bluepillar

./deploy_prod.sh --vault-file teltonika --check
./deploy_prod.sh --vault-file teltonika
```

### Rollback Configuration

```bash
# SSH to server
ssh eboost-prod

# Navigate to service directory
cd /home/ubuntu/Mqtt-Modbus

# List backups (timestamped)
ls -la .env*
# Example: .env.2024-11-17@14:30:00~

# Restore previous version
cp .env.2024-11-17@14:30:00~ .env

# Restart service
docker-compose restart

# Verify
docker logs mqtt_container --tail 50
```

---

## Troubleshooting

### Vault Issues

```bash
# Issue: "Decryption failed"
# Solution: Wrong password
ansible-vault view vars/dev_secrets.yml --vault-password-file .vault_password

# If fails, check password file
cat .vault_password
# Should be single line with password only

# Re-create password file if needed
echo "correct_password" > .vault_password
chmod 600 .vault_password

# Issue: "Vault password file not found"
# Solution: Create the file
echo "your_password" > .vault_password
chmod 600 .vault_password

# Issue: Permission denied on .vault_password
# Solution: Fix permissions
chmod 600 .vault_password
ls -la .vault_password  # Verify: -rw-------

# Issue: File not encrypted
# Solution: Encrypt it
ansible-vault encrypt vars/dev_secrets.yml --vault-password-file .vault_password
```

### Check Deployment Status

```bash
# View deployment result
echo $?  # 0 = success, non-zero = failure

# Check running containers
ssh eboost_dev "docker ps"
ssh eboost-prod "docker ps"

# View service logs
ssh eboost_dev "docker logs mqtt_container --tail 50"
ssh eboost_dev "docker logs -f mqtt_container"  # Follow logs

# Check container stats
ssh eboost_dev "docker stats --no-stream"

# View deployment logs
tail -f deployments.log
grep "PRODUCTION" deployments.log  # Prod deployments only
```

### SSH Connection Issues

```bash
# Test connection
ssh eboost_dev
ssh eboost-prod

# Verify SSH config
cat ~/.ssh/config

# Check SSH key permissions
ls -la ~/.ssh/
chmod 600 ~/.ssh/your_private_key
chmod 644 ~/.ssh/your_private_key.pub

# Test with verbose
ssh -v eboost_dev
```

### Service Not Starting

```bash
# Check service status
ssh eboost_dev "docker ps -a | grep mqtt"

# View detailed logs
ssh eboost_dev "docker logs mqtt_container --tail 100"

# Check env file
ssh eboost_dev "cat /home/ubuntu/Mqtt-Modbus/.env"

# Restart manually
ssh eboost_dev "cd /home/ubuntu/Mqtt-Modbus && docker-compose restart"

# Rebuild if needed
ssh eboost_dev "cd /home/ubuntu/Mqtt-Modbus && docker-compose down && docker-compose up -d --build"
```

### Git Issues on Server

```bash
# SSH to server and check
ssh eboost_dev
cd /home/ubuntu/Mqtt-Modbus

# Check status
git status
git branch

# Check for uncommitted changes
git diff

# Stash changes and pull
git stash
git pull origin develop
git stash pop

# Force pull (use carefully!)
git fetch origin
git reset --hard origin/develop
```

### Ansible Execution Issues

```bash
# Issue: ansible-playbook not found
# Solution: Activate virtual environment
source env/bin/activate
ansible --version

# Issue: Module not found
# Solution: Reinstall requirements
pip install -r requirements.txt

# Issue: Connection timeout
# Solution: Check network and SSH
ping <server-ip>
ssh eboost_dev

# Issue: Permission denied (publickey)
# Solution: Check SSH keys
ssh-add -l  # List loaded keys
ssh-add ~/.ssh/your_private_key
```

---

## Important Notes

### Deployment Behavior

✅ **Smart Deployment:**
- Services only restart if code changed
- Automatic backup of .env files (timestamped format: `.env.YYYY-MM-DD@HH:MM:SS~`)
- Git operations pull latest from correct branch
- Frontend rebuilds automatically if code changed
- Nginx restarts with frontend changes

⚠️ **Key Points:**
- Dev uses `develop` branch automatically
- Prod uses `main` branch automatically
- Microservices use `main` branch
- Loki uses `main` branch
- Can override with `--extra-vars "deploy_branch=feature-branch"`
- Always test on dev before prod
- Dry run (`--check`) is your friend!

### File Permissions

All .env files are deployed with:
- **Mode:** `0600` (owner read/write only)
- **Owner:** ubuntu
- **Backup:** Automatic with timestamp
- **Location:** Same directory as service

### Deployment Logs

**All deployments are logged:**
```bash
# View logs
tail -f deployments.log

# View production deployments only
grep "PRODUCTION" deployments.log

# View specific date
grep "2024-11-17" deployments.log

# Log format:
# [2024-11-17 14:30:00] PRODUCTION deployment started by username
# [2024-11-17 14:30:00] Services: backend,frontend
# [2024-11-17 14:35:00] Deployment SUCCEEDED
```

### Security Best Practices

- ❌ **NEVER** commit `.vault_password` to Git
- ❌ **NEVER** share vault password in Slack/email/plain text
- ❌ **NEVER** commit decrypted secrets files
- ❌ **NEVER** use same password for dev and prod (recommended)
- ✅ **ALWAYS** use encrypted communication for passwords
- ✅ **ALWAYS** use password managers (1Password, LastPass, Bitwarden)
- ✅ **ALWAYS** commit only encrypted vault files
- ✅ **ALWAYS** set `.vault_password` to 600 permissions
- ✅ **ALWAYS** test in dev before deploying to prod

---

## Quick Command Reference

```bash
# ========================================
# VAULT MANAGEMENT (with password file)
# ========================================
ansible-vault encrypt vars/dev_secrets.yml --vault-password-file .vault_password
ansible-vault decrypt vars/dev_secrets.yml --vault-password-file .vault_password
ansible-vault view vars/dev_secrets.yml --vault-password-file .vault_password
ansible-vault edit vars/dev_secrets.yml --vault-password-file .vault_password
ansible-vault rekey vars/dev_secrets.yml --vault-password-file .vault_password \
  --new-vault-password-file .vault_password_new

# ========================================
# VAULT MANAGEMENT (with password prompt)
# ========================================
ansible-vault encrypt vars/dev_secrets.yml --ask-vault-pass
ansible-vault decrypt vars/dev_secrets.yml --ask-vault-pass
ansible-vault view vars/dev_secrets.yml --ask-vault-pass
ansible-vault edit vars/dev_secrets.yml --ask-vault-pass
ansible-vault rekey vars/dev_secrets.yml --ask-vault-pass

# ========================================
# DEVELOPMENT (with password file)
# ========================================
./deploy_dev.sh --vault-file                # Deploy all
./deploy_dev.sh --vault-file mqtt           # Deploy MQTT
./deploy_dev.sh --vault-file --env-only     # Config only
./deploy_dev.sh --vault-file --check        # Dry run

# ========================================
# DEVELOPMENT (with password prompt)
# ========================================
./deploy_dev.sh                             # Deploy all
./deploy_dev.sh mqtt                        # Deploy MQTT
./deploy_dev.sh --env-only                  # Config only
./deploy_dev.sh --check                     # Dry run

# ========================================
# PRODUCTION (with password file)
# ========================================
./deploy_prod.sh --vault-file --check       # Preview (DO FIRST!)
./deploy_prod.sh --vault-file               # Deploy all
./deploy_prod.sh --vault-file mqtt          # Deploy MQTT
./deploy_prod.sh --vault-file --env-only    # Config only

# ========================================
# PRODUCTION (with password prompt)
# ========================================
./deploy_prod.sh --check                    # Preview (DO FIRST!)
./deploy_prod.sh                            # Deploy all
./deploy_prod.sh mqtt                       # Deploy MQTT
./deploy_prod.sh --env-only                 # Config only

# ========================================
# STATUS CHECKS
# ========================================
ssh eboost_dev "docker ps"
ssh eboost-prod "docker ps"
ssh eboost_dev "docker logs mqtt_container --tail 50"
ssh eboost_dev "docker logs -f mqtt_container"
ssh eboost_dev "docker stats --no-stream"

# ========================================
# CONNECTIVITY TESTS
# ========================================
ansible -i inventory/dev dev_server -m ping --vault-password-file .vault_password
ansible -i inventory/prod prod_server -m ping --vault-password-file .vault_password
```

---

## Summary

**Total Services Managed:** 12
- 5 main services (Backend, MQTT, Frontend, Nginx, Loki)
- 7 microservices (BluePillar×3, Teltonika, Victron, Maintenance, BCH)

**Deployment Methods:**
- With password file: `--vault-file` (no prompt)
- With password prompt: no flag (interactive)

**Deployment Time:**
- Single service: ~30-60 seconds
- All services: ~3-5 minutes
- Config only: ~10-15 seconds

**Safety Features:**
- ✅ Dry run mode (`--check`)
- ✅ Automatic backups (timestamped)
- ✅ Production safeguards (double confirmation)
- ✅ Deployment logging
- ✅ Smart restart (only if code changed)
- ✅ Vault encryption for secrets

**Two Ways to Use Vault:**
1. **Password File** (`.vault_password`): No prompts, faster, better for automation
2. **Password Prompt** (`--ask-vault-pass`): More secure, manual input each time

---

**Last Updated:** November 2024  
**Maintained By:** DevOps Team  
**Ansible Version:** 2.14+  
**Python Version:** 3.8+