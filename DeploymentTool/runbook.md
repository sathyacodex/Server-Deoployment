# Eboost Platform – Operations Runbook (Industry Standard)

**Purpose:** Provide on-call engineers and DevOps teams with a concise guide for health checks, troubleshooting, maintenance, and recovery.

## 1. System Architecture Overview

### Service Components
- Backend (Django, Celery, Redis)
- Frontend (React)
- MQTT Client (Mosquitto / custom client)
- Redis (cache + celery broker)
- Loki Stack (Promtail, Backend, HTTP Ingestor, Loki DB)

### Critical Dependencies
- Backend → Redis, Database
- Celery Worker → Redis
- MQTT Client → Broker, Backend APIs
- Frontend → Backend
- Loki → Promtail agents, Disk I/O

### Critical Paths
- **Login & API flow:** Frontend → Backend → DB
- **Realtime flow:** MQTT → MQTT Client → Backend
- **Background processing:** Celery Worker → Redis → Backend
- **Logging:** Promtail → Loki

## 2. Health Monitoring

### Automated (via Ansible Health Checks)
- Container running state (status=running)
- Health=healthy checks
- Restart failures
- Exited containers
- Git branch mismatch
- Disk availability

### Manual Commands
**All containers:**
```bash
docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"
```

**Inspect container logs:**
```bash
docker logs <container_name>
```

**Check app ports:**
```bash
ss -tulnp | grep -E '8000|6379|1883|3100'
```

**Backend health endpoint (if exposed):**
```bash
curl http://localhost:8000/health
```

## 3. Log Management

### Locations
- **Backend logs:** `docker logs eboost_v3_dev`, `docker logs eboost_celery_worker`
- **Frontend logs:** `docker logs realm-react-frontend`
- **MQTT logs:** `docker logs eboost-mqtt-client`
- **Loki logs:** `docker logs logmanager-*`
- **Host system logs:** `/var/log/syslog` (Ubuntu)

### Log Rotation
Docker handles rotation (JSON). For heavy workloads:
`/etc/docker/daemon.json` → log-opts max-size=10m, max-file=5

### Quick Log Analysis
**View errors only:**
```bash
docker logs <container> | grep -i error
```

**View last 100 lines:**
```bash
docker logs --tail 100 <container>
```

## 4. Resource Monitoring

### Disk
```bash
df -h
du -sh /var/lib/docker
```

**Minimums:**
- Root ≥ 5 GB
- Docker partition ≥ 10 GB
- /home ≥ 2 GB

### Memory
```bash
free -h
docker stats
```

### CPU
```bash
top
docker stats
```

### Network
**Check open ports:**
```bash
ss -tulnp
```

**Test external connectivity:**
```bash
curl https://google.com
```

## 5. Routine Maintenance Checklist

### Daily
- Verify all containers running
- Check system CPU/RAM spikes
- Review error logs in Backend / MQTT
- Confirm Promtail → Loki ingestion

### Weekly
- Check disk usage (docker & logs)
- Validate git branches match expected
- Confirm SSL cert expiry (if applicable)
- Restart non-critical containers

### Monthly
- Update OS patches
- Verify Docker CE version
- Rotate unused Docker images (`docker image prune`)

### Quarterly
- Backup Loki database
- Backup all .env files
- Full system security review
- Review deployment rollback completeness

## 6. Troubleshooting Guide (10 Core Scenarios)

Concise diagnosis + actions.

### 1. Service Down / Not Responding
**Check:**
```bash
docker ps | grep <service>
docker logs <service>
```

**Fix:**
- Restart container: `docker restart <service>`
- If failing repeatedly → verify .env + git pull

### 2. High CPU Usage
**Check:**
```bash
top
docker stats
```

**Common Causes:**
- Celery infinite retries
- Backend API loop
- MQTT reconnection storm

**Fix:**
- Restart offending container
- Check Celery queues
- Clear Redis (FLUSHALL) only if safe

### 3. High Memory Usage
**Check:**
```bash
free -h
docker stats
```

**Fix:**
- Restart heavy containers
- Increase swap on host (optional)
- Check for memory leaks in backend code

### 4. Disk Space Issues
**Check:**
```bash
df -h
du -sh /var/lib/docker
```

**Fix:**
- `docker system prune -af`
- Remove unused logs `/var/log/*`
- Expand disk (cloud provider)

### 5. Database Connection Errors
**Check:**
- Test connectivity: `nc -zv <db_host> <db_port>`
- Validate DB creds in .env

**Fix:**
- Restart DB (if managed by you)
- Fix firewall/VPC route issues

### 6. Redis Connection Errors
**Check:**
```bash
docker logs redis_dev
```

**Fix:**
- Restart Redis
- Verify Redis password
- Check if Redis is out of memory

### 7. MQTT Connection Issues
**Check:**
```bash
docker logs eboost-mqtt-client
```

**Fix:**
- Validate MQTT broker endpoint
- Ensure port 1883 open
- Restart MQTT client container

### 8. Deployment Failures
**Check:**
- ansible-run output

**Fix:**
- Rollback triggered automatically (git + env restore)
- Validate all .env templates
- Check git branch mismatches

### 9. Celery Worker Issues
**Check:**
```bash
docker logs eboost_celery_worker
```

**Fix:**
- Clear stuck queues
- Restart worker + beat
- Check Redis connection

### 10. Frontend Not Loading
**Check:**
- Browser console errors
- `docker logs realm-react-frontend`
- Backend API reachable? `curl http://backend:8000/api/...`

**Fix:**
- Rebuild frontend: `docker compose up -d --build`
- Update .env public URLs

## 7. Rollback Procedure (Simple Overview)

(Your playbook already automates all rollback steps.)

**Manual quick rollback (if required):**
```bash
git reset --hard <commit>
cp backup.env .env
docker compose up -d --build
```

## 8. Deployment Commands (for Ops)

### Normal Deployment
```bash
ansible-playbook deploy.yml --vault-password-file .vault_password
```

### Selective Service
```bash
ansible-playbook deploy.yml --tags backend --vault-file .vault_password
```

### Check Mode (Dry Run)
```bash
ansible-playbook deploy.yml --check
```