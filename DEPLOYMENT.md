# Guia de Deploy - Task Manager

Este documento fornece instruções detalhadas para deploy da aplicação Task Manager em diferentes ambientes.

## 📋 Índice

- [Ambientes de Deploy](#ambientes-de-deploy)
- [Deploy em Produção](#deploy-em-produção)
- [Deploy em Staging](#deploy-em-staging)
- [Deploy com Docker Swarm](#deploy-com-docker-swarm)
- [Deploy com Kubernetes](#deploy-com-kubernetes)
- [Monitoramento em Produção](#monitoramento-em-produção)
- [Backup Automatizado](#backup-automatizado)

## 🌍 Ambientes de Deploy

### Desenvolvimento
- Ambiente local com hot-reload
- pgAdmin habilitado
- Logs em modo debug
- Dados de teste

### Staging
- Ambiente de testes
- Configuração similar à produção
- Dados de teste controlados
- Monitoramento básico

### Produção
- Ambiente otimizado
- Segurança máxima
- Backup automatizado
- Monitoramento completo

## 🚀 Deploy em Produção

### 1. Preparação do Servidor

\`\`\`bash
# Atualizar sistema
sudo apt update && sudo apt upgrade -y

# Instalar Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sh get-docker.sh

# Instalar Docker Compose
sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose

# Criar usuário para aplicação
sudo useradd -m -s /bin/bash taskmanager
sudo usermod -aG docker taskmanager
\`\`\`

### 2. Configuração de Produção

\`\`\`bash
# Clonar repositório
git clone <repository-url> /opt/taskmanager
cd /opt/taskmanager

# Configurar ambiente de produção
./scripts/env-manager.sh create production
./scripts/env-manager.sh switch production

# Gerar senhas seguras
./scripts/env-manager.sh passwords production

# Configurar segurança
./scripts/security-setup.sh
\`\`\`

### 3. Configuração de Firewall

\`\`\`bash
# Configurar UFW
sudo ufw allow ssh
sudo ufw allow 3000/tcp
sudo ufw allow 443/tcp
sudo ufw allow 80/tcp
sudo ufw --force enable
\`\`\`

### 4. Deploy com SSL (Nginx + Let's Encrypt)

\`\`\`yaml
# docker-compose.prod.yml
version: '3.8'

services:
  app:
    build:
      context: .
      dockerfile: Dockerfile
      target: production
    container_name: task-manager-app
    environment:
      - NODE_ENV=production
      - DB_HOST=postgres
      - DB_PORT=5432
      - DB_NAME=${POSTGRES_DB}
      - DB_USER=${DB_USER}
      - DB_PASSWORD=${DB_PASSWORD}
    depends_on:
      postgres:
        condition: service_healthy
    networks:
      - app-network
    restart: unless-stopped

  postgres:
    image: postgres:15-alpine
    container_name: task-manager-db
    environment:
      - POSTGRES_DB=${POSTGRES_DB}
      - POSTGRES_USER=${POSTGRES_USER}
      - POSTGRES_PASSWORD=${POSTGRES_PASSWORD}
    volumes:
      - postgres_data:/var/lib/postgresql/data
      - ./init-scripts:/docker-entrypoint-initdb.d
    networks:
      - app-network
    restart: unless-stopped

  nginx:
    image: nginx:alpine
    container_name: task-manager-nginx
    ports:
      - "80:80"
      - "443:443"
    volumes:
      - ./nginx.conf:/etc/nginx/nginx.conf
      - ./ssl:/etc/nginx/ssl
    depends_on:
      - app
    networks:
      - app-network
    restart: unless-stopped

volumes:
  postgres_data:
    driver: local

networks:
  app-network:
    driver: bridge
\`\`\`

### 5. Configuração do Nginx

\`\`\`nginx
# nginx.conf
events {
    worker_connections 1024;
}

http {
    upstream app {
        server app:3000;
    }

    server {
        listen 80;
        server_name your-domain.com;
        return 301 https://$server_name$request_uri;
    }

    server {
        listen 443 ssl http2;
        server_name your-domain.com;

        ssl_certificate /etc/nginx/ssl/cert.pem;
        ssl_certificate_key /etc/nginx/ssl/key.pem;

        location / {
            proxy_pass http://app;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
        }

        location /health {
            proxy_pass http://app/health;
            access_log off;
        }
    }
}
\`\`\`

## 🧪 Deploy em Staging

### 1. Configuração de Staging

\`\`\`bash
# Criar ambiente de staging
./scripts/env-manager.sh create staging
./scripts/env-manager.sh switch staging

# Configurar com dados de teste
docker-compose -f docker-compose.yml -f docker-compose.staging.yml up -d
\`\`\`

### 2. Docker Compose para Staging

\`\`\`yaml
# docker-compose.staging.yml
version: '3.8'

services:
  app:
    environment:
      - NODE_ENV=staging
      - ENABLE_DEBUG_ROUTES=true
    ports:
      - "3001:3000"

  postgres:
    environment:
      - POSTGRES_DB=taskdb_staging
    volumes:
      - postgres_staging_data:/var/lib/postgresql/data

volumes:
  postgres_staging_data:
    driver: local
\`\`\`

## 🐳 Deploy com Docker Swarm

### 1. Inicializar Swarm

\`\`\`bash
# Inicializar swarm
docker swarm init

# Criar rede overlay
docker network create -d overlay task-manager-network
\`\`\`

### 2. Stack para Swarm

\`\`\`yaml
# docker-stack.yml
version: '3.8'

services:
  app:
    image: taskmanager:latest
    deploy:
      replicas: 3
      update_config:
        parallelism: 1
        delay: 10s
      restart_policy:
        condition: on-failure
    environment:
      - NODE_ENV=production
    networks:
      - task-manager-network

  postgres:
    image: postgres:15-alpine
    deploy:
      replicas: 1
      placement:
        constraints:
          - node.role == manager
    environment:
      - POSTGRES_DB=${POSTGRES_DB}
      - POSTGRES_USER=${POSTGRES_USER}
      - POSTGRES_PASSWORD=${POSTGRES_PASSWORD}
    volumes:
      - postgres_data:/var/lib/postgresql/data
    networks:
      - task-manager-network

volumes:
  postgres_data:
    driver: local

networks:
  task-manager-network:
    driver: overlay
    attachable: true
\`\`\`

### 3. Deploy da Stack

\`\`\`bash
# Deploy
docker stack deploy -c docker-stack.yml taskmanager

# Verificar serviços
docker service ls

# Escalar aplicação
docker service scale taskmanager_app=5
\`\`\`

## ☸️ Deploy com Kubernetes

### 1. Manifests Kubernetes

\`\`\`yaml
# k8s/namespace.yaml
apiVersion: v1
kind: Namespace
metadata:
  name: taskmanager
\`\`\`

\`\`\`yaml
# k8s/configmap.yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: app-config
  namespace: taskmanager
data:
  NODE_ENV: "production"
  DB_HOST: "postgres-service"
  DB_PORT: "5432"
\`\`\`

\`\`\`yaml
# k8s/secret.yaml
apiVersion: v1
kind: Secret
metadata:
  name: app-secrets
  namespace: taskmanager
type: Opaque
data:
  POSTGRES_PASSWORD: <base64-encoded-password>
  DB_PASSWORD: <base64-encoded-password>
\`\`\`

\`\`\`yaml
# k8s/postgres.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: postgres
  namespace: taskmanager
spec:
  replicas: 1
  selector:
    matchLabels:
      app: postgres
  template:
    metadata:
      labels:
        app: postgres
    spec:
      containers:
      - name: postgres
        image: postgres:15-alpine
        env:
        - name: POSTGRES_DB
          value: "taskdb"
        - name: POSTGRES_USER
          value: "postgres"
        - name: POSTGRES_PASSWORD
          valueFrom:
            secretKeyRef:
              name: app-secrets
              key: POSTGRES_PASSWORD
        volumeMounts:
        - name: postgres-storage
          mountPath: /var/lib/postgresql/data
      volumes:
      - name: postgres-storage
        persistentVolumeClaim:
          claimName: postgres-pvc
---
apiVersion: v1
kind: Service
metadata:
  name: postgres-service
  namespace: taskmanager
spec:
  selector:
    app: postgres
  ports:
  - port: 5432
    targetPort: 5432
\`\`\`

### 2. Deploy no Kubernetes

\`\`\`bash
# Aplicar manifests
kubectl apply -f k8s/

# Verificar pods
kubectl get pods -n taskmanager

# Verificar logs
kubectl logs -f deployment/app -n taskmanager
\`\`\`

## 📊 Monitoramento em Produção

### 1. Prometheus + Grafana

\`\`\`yaml
# monitoring/docker-compose.monitoring.yml
version: '3.8'

services:
  prometheus:
    image: prom/prometheus
    container_name: prometheus
    ports:
      - "9090:9090"
    volumes:
      - ./prometheus.yml:/etc/prometheus/prometheus.yml
    networks:
      - monitoring

  grafana:
    image: grafana/grafana
    container_name: grafana
    ports:
      - "3001:3000"
    environment:
      - GF_SECURITY_ADMIN_PASSWORD=admin
    volumes:
      - grafana_data:/var/lib/grafana
    networks:
      - monitoring

volumes:
  grafana_data:

networks:
  monitoring:
    driver: bridge
\`\`\`

### 2. Alertas

\`\`\`yaml
# alerts.yml
groups:
- name: taskmanager
  rules:
  - alert: AppDown
    expr: up{job="taskmanager"} == 0
    for: 1m
    labels:
      severity: critical
    annotations:
      summary: "Task Manager application is down"

  - alert: HighMemoryUsage
    expr: container_memory_usage_bytes{name="task-manager-app"} > 500000000
    for: 5m
    labels:
      severity: warning
    annotations:
      summary: "High memory usage detected"
\`\`\`

## 💾 Backup Automatizado

### 1. Script de Backup

\`\`\`bash
#!/bin/bash
# backup-cron.sh

BACKUP_DIR="/opt/backups/taskmanager"
DATE=$(date +%Y%m%d_%H%M%S)
RETENTION_DAYS=30

# Criar diretório de backup
mkdir -p $BACKUP_DIR

# Backup do banco de dados
docker exec task-manager-db pg_dump -U postgres taskdb > "$BACKUP_DIR/db_backup_$DATE.sql"

# Backup dos volumes
docker run --rm -v task_manager_postgres_data:/data -v $BACKUP_DIR:/backup alpine tar czf /backup/volume_backup_$DATE.tar.gz -C /data .

# Limpar backups antigos
find $BACKUP_DIR -name "*.sql" -mtime +$RETENTION_DAYS -delete
find $BACKUP_DIR -name "*.tar.gz" -mtime +$RETENTION_DAYS -delete

echo "Backup completed: $DATE"
\`\`\`

### 2. Configurar Cron

\`\`\`bash
# Adicionar ao crontab
crontab -e

# Backup diário às 2h
0 2 * * * /opt/taskmanager/backup-cron.sh >> /var/log/taskmanager-backup.log 2>&1
\`\`\`

## 🔄 CI/CD Pipeline

### 1. GitHub Actions

\`\`\`yaml
# .github/workflows/deploy.yml
name: Deploy to Production

on:
  push:
    branches: [main]

jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
    - uses: actions/checkout@v2
    
    - name: Deploy to server
      uses: appleboy/ssh-action@v0.1.4
      with:
        host: ${{ secrets.HOST }}
        username: ${{ secrets.USERNAME }}
        key: ${{ secrets.SSH_KEY }}
        script: |
          cd /opt/taskmanager
          git pull origin main
          docker-compose build
          docker-compose up -d
          docker system prune -f
\`\`\`

### 2. Rollback Strategy

\`\`\`bash
# rollback.sh
#!/bin/bash

BACKUP_TAG=${1:-previous}

echo "Rolling back to $BACKUP_TAG..."

# Parar serviços atuais
docker-compose down

# Restaurar imagem anterior
docker tag taskmanager:$BACKUP_TAG taskmanager:latest

# Restaurar banco de dados
./scripts/setup-volumes.sh restore backups/db_backup_before_deploy.sql

# Reiniciar serviços
docker-compose up -d

echo "Rollback completed"
\`\`\`

---

**Para mais informações sobre deploy, consulte a documentação oficial do Docker e Kubernetes.**
