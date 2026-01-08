# Eboost Deployment Runbook
**Works on Linux, macOS, and Windows (WSL)**

---

## Prerequisites

- Python 3.8+
- Git
- SSH access to servers
- Vault password (obtain from team lead privately)
- SSH private key file (.pem)

---

## Part 1: Initial Setup

### For Linux/macOS Users

1. Navigate to project directory

```
cd ~/eboost/PortalBuildTools
```

2. Create virtual environment (first time only)

```
python3 -m venv env
```

3. Activate virtual environment

```
source env/bin/activate
```

4. Install Ansible

```
pip install -r requirements.txt
```

### For Windows Users

#### Step 1: Install WSL

Open PowerShell as Administrator and run:

```
wsl --install -d Ubuntu-24.04
```

Restart computer when prompted.

#### Step 2: Setup Ubuntu in WSL

Open "Ubuntu" from Start menu. Create username and password when prompted.

1. Update packages

```
sudo apt update && sudo apt upgrade -y
```

2. Install required tools

```
sudo apt install git python3 python3-venv python3-pip -y
```

#### Step 3: Clone Repository

1. Navigate to home directory

```
cd ~
```

2. Clone repository using SSH

```
git clone git@github.com:your-org/eboost.git Ansible
```

If repository already exists:

```
cd ~/PortalBuildTools
git pull
```

#### Step 4: Setup Python Environment

1. Navigate to Ansible directory

```
cd ~/PortalBuildTools
```

2. Create virtual environment

```
python3 -m venv env
```

3. Activate virtual environment

```
source env/bin/activate
```

4. Install requirements

```
pip install -r requirements.txt
```

#### Step 5: Copy SSH Keys to WSL

1. Create .ssh directory

```
mkdir -p ~/.ssh
chmod 700 ~/.ssh
```

2. Copy SSH key from Windows to WSL

From Windows Downloads folder:

```
cp /mnt/c/Users/<YOUR_WINDOWS_USERNAME>/Downloads/your_key.pem ~/.ssh/
chmod 600 ~/.ssh/your_key.pem
```

From Windows .ssh folder:

```
cp /mnt/c/Users/<YOUR_WINDOWS_USERNAME>/.ssh/your_key.pem ~/.ssh/
chmod 600 ~/.ssh/your_key.pem
```

---

## Part 2: Configure SSH Access

### Understanding SSH Configuration

Before connecting to servers, you need to configure SSH access. There are two ways to do this.

### Option A: Direct IP in Inventory (Simpler for Teams)

**When to use:** Multiple team members need the same configuration.

#### Development Server

1. Open development inventory file

```
nano inventory/dev
```

2. Add the following configuration

```
[dev_server]
<DEV_SERVER_IP>

[dev_server:vars]
ansible_python_interpreter=/usr/bin/python3
ansible_user=ubuntu
ansible_ssh_private_key_file=~/.ssh/your_key.pem
deploy_branch=develop
requires_sudo=no
env_name=development
```

Save: Ctrl+O → Enter → Ctrl+X

#### Production Server

1. Open production inventory file

```
nano inventory/prod
```

2. Add the following configuration

```
[prod_server]
<PROD_SERVER_IP>

[prod_server:vars]
ansible_python_interpreter=/usr/bin/python3
ansible_user=ubuntu
ansible_ssh_private_key_file=~/.ssh/your_key.pem
deploy_branch=main
requires_sudo=no
env_name=production
```

Save: Ctrl+O → Enter → Ctrl+X

3. Test Ansible connection

```
ansible dev_server -i inventory/dev -m ping
```

Expected output: SUCCESS

**After successful test, skip to Part 3: Setup Vault Password**

---

### Option B: SSH Config with Aliases (Recommended for Personal Use)

**When to use:** You frequently SSH to servers manually and want simpler commands.

#### Step 1: Create SSH Config File

1. Open SSH config file

```
nano ~/.ssh/config
```

2. Add server configurations

```
Host eboost_dev
    HostName <DEV_SERVER_IP>
    User ubuntu
    IdentityFile ~/.ssh/your_key.pem
    StrictHostKeyChecking no

Host eboost_prod
    HostName <PROD_SERVER_IP>
    User ubuntu
    IdentityFile ~/.ssh/your_key.pem
    StrictHostKeyChecking no
```

Save: Ctrl+O → Enter → Ctrl+X

3. Set correct permissions

```
chmod 600 ~/.ssh/config
```

#### Step 2: Configure Ansible Inventory

**Development Server**

1. Open development inventory file

```
nano inventory/dev
```

2. Add the following configuration

```
[dev_server]
eboost_dev

[dev_server:vars]
ansible_python_interpreter=/usr/bin/python3
ansible_user=ubuntu
deploy_branch=develop
requires_sudo=no
env_name=development
```

Save: Ctrl+O → Enter → Ctrl+X

**Production Server**

1. Open production inventory file

```
nano inventory/prod
```

2. Add the following configuration

```
[prod_server]
eboost_prod

[prod_server:vars]
ansible_python_interpreter=/usr/bin/python3
ansible_user=ubuntu
deploy_branch=main
requires_sudo=no
env_name=production
```

Save: Ctrl+O → Enter → Ctrl+X

#### Step 3: Test SSH Connection

1. Test SSH alias

```
ssh eboost_dev
```

You should connect without password prompt.

2. Exit from server

```
exit
```

3. Test Ansible connection

```
ansible dev_server -i inventory/dev -m ping
```

Expected output: SUCCESS

---

### Which Option Should You Choose?

| Feature | Option A | Option B |
|---------|----------|----------|
| Setup complexity | 1 step | 2 steps |
| Manual SSH command | ssh ubuntu@IP -i key | ssh eboost_dev |
| Ansible deployment | Works | Works |
| Team sharing | Easier | Personal only |
| Frequent manual SSH | Longer command | Shorter command |

**Choose Option A** if multiple team members share the same setup.

**Choose Option B** if you SSH to servers frequently and want shorter commands.

---

## Part 3: Setup Vault Password

**Important:** The vault password will be provided to you privately by your team lead. Do not share this password.

1. Create vault password file

```
nano .vault_password
```

2. Paste the vault password you received

3. Save and exit

Save: Ctrl+O → Enter → Ctrl+X

4. Secure the file

```
chmod 600 .vault_password
```

**Never commit .vault_password to git**

---

## Part 4: Deployment

### Deploy to Development

#### First Time Only

Make deployment script executable:

```
chmod +x deploy_dev.sh
```

#### Test Deployment (Dry Run)

Run without making actual changes:

```
./deploy_dev.sh --vault-file --check
```

#### Deploy All Services

```
./deploy_dev.sh --vault-file
```

#### Deploy Specific Service

Deploy backend only:

```
./deploy_dev.sh backend --vault-file
```

Deploy frontend only:

```
./deploy_dev.sh frontend --vault-file
```

Deploy MQTT only:

```
./deploy_dev.sh mqtt --vault-file
```

Deploy Loki only:

```
./deploy_dev.sh loki --vault-file
```

#### Deploy Multiple Services

```
./deploy_dev.sh backend frontend --vault-file
```

---

### Deploy to Production

#### First Time Only

Make deployment script executable:

```
chmod +x deploy_prod.sh
```

#### Test Deployment (Dry Run)

Run without making actual changes:

```
./deploy_prod.sh --vault-file --check
```

#### Deploy All Services

```
./deploy_prod.sh --vault-file
```

#### Deploy Specific Service

Deploy backend only:

```
./deploy_prod.sh backend --vault-file
```

---

## Part 5: Verification

### Check Running Containers

**Option 1: Using Ansible**

```
ansible dev_server -i inventory/dev -a "docker ps"
```

**Option 2: Direct SSH**

If using Option A (Direct IP):

```
ssh -i ~/.ssh/your_key.pem ubuntu@<DEV_SERVER_IP>
docker ps
exit
```

If using Option B (SSH Config):

```
ssh eboost_dev
docker ps
exit
```

---

### View Container Logs

**Option 1: Using Ansible**

View backend logs:

```
ansible dev_server -i inventory/dev -a "docker logs eboost_v3_dev --tail 50"
```

View Celery worker logs:

```
ansible dev_server -i inventory/dev -a "docker logs eboost_celery_worker --tail 50"
```

**Option 2: Direct SSH**

If using Option A (Direct IP):

```
ssh -i ~/.ssh/your_key.pem ubuntu@<DEV_SERVER_IP>
docker logs eboost_v3_dev --tail 50
docker logs eboost_celery_worker --tail 50
exit
```

If using Option B (SSH Config):

```
ssh eboost_dev
docker logs eboost_v3_dev --tail 50
docker logs eboost_celery_worker --tail 50
exit
```

---

## Common Commands Reference

### Deployment Commands

Deploy all services to development:

```
./deploy_dev.sh --vault-file
```

Deploy backend only:

```
./deploy_dev.sh backend --vault-file
```

Deploy frontend only:

```
./deploy_dev.sh frontend --vault-file
```

Deploy MQTT only:

```
./deploy_dev.sh mqtt --vault-file
```

Deploy Loki only:

```
./deploy_dev.sh loki --vault-file
```

Dry run without changes:

```
./deploy_dev.sh --vault-file --check
```

---

### Direct Ansible Commands

Deploy specific service:

```
ansible-playbook -i inventory/dev deploy.yml --tags backend --vault-password-file .vault_password
```

Deploy multiple services:

```
ansible-playbook -i inventory/dev deploy.yml --tags backend,frontend --vault-password-file .vault_password
```

Dry run:

```
ansible-playbook -i inventory/dev deploy.yml --check --vault-password-file .vault_password
```

Check connectivity:

```
ansible dev_server -i inventory/dev -m ping
```

---

## Troubleshooting

### SSH Connection Failed

1. Check SSH key permissions

```
chmod 600 ~/.ssh/your_key.pem
ls -la ~/.ssh/
```

2. Test SSH connection manually

If using Option A (Direct IP):

```
ssh -i ~/.ssh/your_key.pem ubuntu@<SERVER_IP>
```

If using Option B (SSH Config):

```
ssh -v eboost_dev
```

3. Verify your configuration

For Option A, check inventory:

```
cat inventory/dev
```

For Option B, check SSH config:

```
cat ~/.ssh/config
```

---

### Vault Password Issues

1. Check if vault password file exists

```
ls -la .vault_password
```

2. Fix file permissions

```
chmod 600 .vault_password
```

3. Test vault access

```
ansible-vault view vars/dev_secrets.yml --vault-password-file .vault_password
```

---

### Virtual Environment Not Activated

**Symptom:** Error message "ansible: command not found"

**Solution:** Activate virtual environment

For Linux/macOS:

```
cd ~/eboost/PortalBuildTools
source env/bin/activate
```

For Windows WSL:

```
cd ~/PortalBuildTools
source env/bin/activate
```

You should see (env) in your prompt.

---

### Permission Denied on Scripts (Windows WSL)

Fix script permissions:

```
chmod +x deploy_dev.sh deploy_prod.sh
```

---

### Cannot Find Repository (Windows WSL)

1. Check current directory

```
pwd
```

Should show: /home/your_username/PortalBuildTools

2. If in Windows filesystem (shows /mnt/c/...), navigate to WSL home

```
cd ~/PortalBuildTools
```

---

## Platform-Specific Notes

### Linux/macOS
- Use native terminal
- Project location: ~/eboost/PortalBuildTools or ~/PycharmProjects/eboost/PortalBuildTools
- Everything works natively

### Windows (WSL)
- Work inside WSL Ubuntu terminal, not Windows PowerShell
- Project location: ~/PortalBuildTools (in WSL filesystem)
- Do not edit files from Windows to avoid permission issues
- Use VS Code with WSL extension for file editing
- SSH keys must be in WSL: ~/.ssh/ (not Windows .ssh folder)

---

## Pre-Deployment Checklist

### First Time Setup

1. Install prerequisites (Python, Git, WSL if Windows)
2. Clone repository
3. Create virtual environment
4. Install requirements
5. Copy SSH keys (Windows: copy to WSL)
6. Choose configuration method (Option A or B)
7. Configure Ansible inventory files
8. Create vault password file (password received privately)
9. Test Ansible connection with ping

### Before Each Deployment

1. Activate virtual environment

```
source env/bin/activate
```

2. Pull latest code

```
git pull
```

3. Run dry run to preview changes

```
./deploy_dev.sh --vault-file --check
```

4. Review changes carefully

5. Execute deployment

```
./deploy_dev.sh --vault-file
```

6. Verify deployment

Using Ansible:

```
ansible dev_server -i inventory/dev -a "docker ps"
```

Using SSH (Option B):

```
ssh eboost_dev
docker ps
exit
```

---

## Important Reminders

- Always activate virtual environment before deployment
- Never commit .vault_password to git
- Always test with dry run before actual deployment
- Windows users must work inside WSL, not PowerShell
- Services restart only when code changes are detected
- Vault password is confidential and shared privately

---

## Getting Help

Before requesting help, collect the following information:

1. Your platform (Linux/macOS/Windows WSL)
2. Ansible version

```
ansible --version
```

3. Python version

```
python3 --version
```

4. Full error message
5. Command you executed

---
Manual Task Tracking Template
Use this template to track completion of manual tasks after each deployment:


[ ] Pre-deployment validation (disk, Docker, ports)
[ ] Post-deployment smoke tests (API, Redis, MQTT, DB, Frontend)
[ ] Old backup cleanup
[ ] Failed deployment cleanup (if applicable)

[ ] Database migrations verified
[ ] Team notification sent
[ ] Deployment metrics recorded
[ ] Service dependencies checked
[ ] Log rotation (if needed)

[ ] Security scan completed
[ ] Performance baseline recorded
[ ] Configuration drift check