# Portal Build Tools - Quick Runbook

**Version:** 1.0 | **Updated:** January 5, 2026

---

## 📁 Directory Structure

```
PortalBuildTools/
├── BuildTool/          # Terraform (AWS infrastructure)
├── DeploymentTool/     # Ansible (server setup & deployment)
└── scripts/            # Installation scripts
```

---

## 🔧 Prerequisites & Installation

### Step 0: Install Dependencies

**Choose your OS:**

#### **Linux:**
```bash
cd ~/PycharmProjects/eboost/PortalBuildTools/scripts
chmod +x install-dependencies.sh
./install-dependencies.sh
```

#### **macOS:**
```bash
cd ~/PycharmProjects/eboost/PortalBuildTools/scripts
chmod +x install-dependencies-macos.sh
./install-dependencies-macos.sh
```

#### **Windows:**
```powershell
cd C:\path\to\PortalBuildTools\scripts
.\install-dependencies-windows.ps1
```

**What gets installed:**
- Terraform
- Ansible
- AWS CLI
- Python 3
- Required Python packages

---

### Configure AWS Credentials

```bash
# Configure AWS profile
aws configure --profile sat_dev

# Test credentials
aws sts get-caller-identity --profile sat_dev
```

---

### Setup SSH Keys

```bash
# Add SSH keys for GitHub and AWS
ssh-add ~/.ssh/github-key
ssh-add ~/.ssh/aws-key.pem

# Verify
ssh-add -l
```

---

## 🚀 Deployment Workflows

### **A. Fresh Instance (New Server)**

#### 1. Create Infrastructure
```bash
cd BuildTool/
terraform init
cp terraform.tfvars.example terraform.tfvars
vim terraform.tfvars    # Edit: aws_region, key_name, instance_type
terraform plan
terraform apply
terraform output instance_public_ip    # Save this IP!
```

#### 2. Update Inventory
```bash
cd ../DeploymentTool/
vim inventory/eboost_infra.ini    # Add IP from step 1

# Test connection
ansible -i inventory/eboost_infra.ini eboost_infra -m ping
```

#### 3. Bootstrap Server
```bash
ansible-playbook -i inventory/eboost_infra.ini bootstrap.yml
# Installs: Docker, clones repos, sets up PostgreSQL
```

#### 4. Deploy Services
```bash
ansible-playbook -i inventory/eboost_infra.ini deploy.yml \
  --extra-vars "target_hosts=eboost_infra deploy_branch=develop force_deploy=true"
# Deploys: Backend, Frontend, MQTT, Loki, Nginx
```

**Total Time:** ~30-40 minutes

---

### **B. Update Existing Server**

```bash
cd DeploymentTool/
ansible-playbook -i inventory/dev.ini deploy.yml \
  --extra-vars "target_hosts=dev_server deploy_branch=develop"
```

**Time:** ~10-15 minutes

---

### **C. Deploy Specific Service**

```bash
cd DeploymentTool/

# Backend only
ansible-playbook -i inventory/dev.ini deploy.yml \
  --extra-vars "target_hosts=dev_server deploy_branch=develop" \
  --tags backend

# Frontend only
ansible-playbook -i inventory/dev.ini deploy.yml \
  --extra-vars "target_hosts=dev_server deploy_branch=develop" \
  --tags frontend

# Multiple services
ansible-playbook -i inventory/dev.ini deploy.yml \
  --extra-vars "target_hosts=dev_server deploy_branch=develop" \
  --tags "backend,frontend,nginx"
```

**Available Tags:** `backend`, `frontend`, `mqtt`, `loki`, `nginx`, `env_files`

---

## 🔍 Common Operations

### Check Status

```bash
cd DeploymentTool/

# All containers
ansible -i inventory/dev.ini dev_server -a "docker ps"

# Specific logs
ansible -i inventory/dev.ini dev_server -a "docker logs eboost_v3_dev --tail 50"
ansible -i inventory/dev.ini dev_server -a "docker logs nginx-proxy --tail 50"

# Health check
ansible -i inventory/dev.ini dev_server -a "docker ps --filter 'health=unhealthy'"
```

---

### Restart Service

```bash
cd DeploymentTool/

# Specific container
ansible -i inventory/dev.ini dev_server -a "docker restart eboost_v3_dev"

# All backend services
ansible -i inventory/dev.ini dev_server -a "cd /home/ubuntu/realm-backend && docker compose restart"

# Force rebuild all
ansible-playbook -i inventory/dev.ini deploy.yml \
  --extra-vars "target_hosts=dev_server deploy_branch=develop force_deploy=true"
```

---

### Update Environment Variables

```bash
cd DeploymentTool/

# Edit secrets
ansible-vault edit vars/dev_secrets.yml

# Deploy only env files
ansible-playbook -i inventory/dev.ini deploy.yml \
  --extra-vars "target_hosts=dev_server" \
  --tags env_files

# Restart affected services
ansible -i inventory/dev.ini dev_server -a "docker restart eboost_v3_dev"
```

---

### Database Operations

```bash
cd DeploymentTool/

# Connect to PostgreSQL
ansible -i inventory/dev.ini dev_server -a "docker exec -it postgres_main psql -U postgres -d eboost_db"

# Backup
ansible -i inventory/dev.ini dev_server -a "docker exec postgres_main pg_dump -U postgres eboost_db > ~/backup_$(date +%Y%m%d).sql"

# Restore
ansible -i inventory/dev.ini dev_server -a "docker exec -i postgres_main psql -U postgres eboost_db < ~/backup.sql"
```

---

### View Logs

```bash
cd DeploymentTool/

# Follow logs
ansible -i inventory/dev.ini dev_server -a "docker logs -f eboost_v3_dev"

# Last 100 lines
ansible -i inventory/dev.ini dev_server -a "docker logs --tail 100 eboost_v3_dev"

# All services
ansible -i inventory/dev.ini dev_server -a "docker compose logs" -a "chdir=/home/ubuntu/realm-backend"
```

---

### Check Disk & Resources

```bash
cd DeploymentTool/

# Disk space
ansible -i inventory/dev.ini dev_server -a "df -h"

# Docker disk usage
ansible -i inventory/dev.ini dev_server -a "docker system df"

# Clean Docker
ansible -i inventory/dev.ini dev_server -a "docker system prune -af"

# Memory usage
ansible -i inventory/dev.ini dev_server -a "free -h"

# Container stats
ansible -i inventory/dev.ini dev_server -a "docker stats --no-stream"
```

---

## 🔄 Rollback

### Automatic Rollback
- **Built-in**: Deployment auto-rolls back if health checks fail
- **No action needed**

### Manual Rollback
```bash
cd DeploymentTool/

# Check backups
ansible -i inventory/dev.ini dev_server -a "ls -la /home/ubuntu/.deployment_backups/"

# Rollback backend
ansible -i inventory/dev.ini dev_server -m shell -a "
cd /home/ubuntu/realm-backend && 
git reset --hard <COMMIT_HASH> && 
docker compose up -d --build
"
```

---

## 🗑️ Destroy Infrastructure

```bash
cd BuildTool/

# Preview
terraform plan -destroy

# Destroy
terraform destroy
```

⚠️ **Warning:** This deletes everything! All data will be lost.

---

## 🐛 Troubleshooting

### Can't Connect to Server
```bash
# Test SSH
ssh -i ~/.ssh/your-key.pem ubuntu@<instance-ip>

# Check inventory
cat DeploymentTool/inventory/dev.ini

# Verbose ping
ansible -i inventory/dev.ini dev_server -m ping -vvv
```

### Container Won't Start
```bash
# Check logs
ansible -i inventory/dev.ini dev_server -a "docker logs <container-name> --tail 200"

# Check if port is in use
ansible -i inventory/dev.ini dev_server -a "ss -tuln | grep <port>"

# Restart Docker
ansible -i inventory/dev.ini dev_server -a "sudo systemctl restart docker"
```

### Git Clone Fails
```bash
# Ensure SSH key is added
ssh-add ~/.ssh/github-key

# Re-run with agent forwarding
ansible-playbook -i inventory/dev.ini bootstrap.yml --ssh-common-args="-A"
```

### Database Connection Error
```bash
# Check PostgreSQL status
ansible -i inventory/dev.ini dev_server -a "docker exec postgres_main pg_isready -U postgres"

# Check if container is running
ansible -i inventory/dev.ini dev_server -a "docker ps | grep postgres"

# Restart PostgreSQL
ansible -i inventory/dev.ini dev_server -a "docker restart postgres_main"
```

### Terraform State Locked
```bash
cd BuildTool/
terraform force-unlock <LOCK_ID>
```

---

## 📋 Quick Reference

### Ansible Variables

| Variable | Purpose | Example |
|----------|---------|---------|
| `target_hosts` | Which inventory group | `dev_server`, `prod_server`, `eboost_infra` |
| `deploy_branch` | Git branch | `develop`, `main`, `feature/xyz` |
| `force_deploy` | Rebuild without git check | `true`, `false` |

### Ansible Tags

| Tag | Deploys |
|-----|---------|
| `backend` | Django + Celery + Redis |
| `frontend` | React app |
| `mqtt` | MQTT broker |
| `loki` | Logging stack |
| `nginx` | Reverse proxy |
| `env_files` | Only .env files |

### Service Locations on Server

| Service | Path |
|---------|------|
| Backend | `/home/ubuntu/realm-backend` |
| Frontend | `/home/ubuntu/realm-react-frontend` |
| MQTT | `/home/ubuntu/Mqtt-Modbus` |
| Loki | `/home/ubuntu/loki-logging` |
| Nginx | `/home/ubuntu/nginx-conf` |
| PostgreSQL | `/home/ubuntu/postgresql/data` |
| Backups | `/home/ubuntu/.deployment_backups` |

### Container Names

| Service | Container Name |
|---------|---------------|
| Backend | `eboost_v3_dev` |
| Celery Worker | `eboost_celery_worker` |
| Celery Beat | `eboost_celery_beat` |
| Redis | `redis_dev` |
| Frontend | `realm-react-frontend` |
| MQTT | `eboost-mqtt-client` |
| PostgreSQL | `postgres_main` |
| Nginx | `nginx-proxy` |

---

## ✅ Pre-Deployment Checklist

- [ ] AWS credentials configured
- [ ] SSH keys added (`ssh-add -l`)
- [ ] Correct inventory file selected
- [ ] Vault password available
- [ ] Server accessible (`ansible -m ping`)
- [ ] Backup created (if production)
- [ ] Team notified

---

## 🆘 Common Errors

| Error | Cause | Fix |
|-------|-------|-----|
| `Connection refused` | Service down or port closed | Check `docker ps`, restart service |
| `Permission denied (publickey)` | SSH key issue | Check key path and permissions |
| `FileNotFoundError` in logs | Log rotation bug | Update logging config (see troubleshooting doc) |
| `Unhealthy container` | Health check failing | Check logs, verify dependencies |
| `Port already in use` | Port conflict | Stop conflicting service |
| `Vault password error` | Wrong password | Check `.vault_password` file |

---

**End of Runbook**
