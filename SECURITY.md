# Guia de Segurança - Task Manager

Este documento detalha as práticas de segurança implementadas no projeto Task Manager e fornece diretrizes para manter a aplicação segura.

## 🔒 Visão Geral de Segurança

### Princípios de Segurança Implementados

1. **Defesa em Profundidade**: Múltiplas camadas de segurança
2. **Princípio do Menor Privilégio**: Acesso mínimo necessário
3. **Segurança por Design**: Segurança integrada desde o início
4. **Fail Secure**: Falhas seguras por padrão

## 🛡️ Medidas de Segurança Implementadas

### 1. Segurança de Container

#### Usuários Não-Root
\`\`\`dockerfile
# Dockerfile - Criação de usuário não-root
RUN addgroup -g 1001 -S nodejs && \
    adduser -S nodejs -u 1001

USER nodejs
\`\`\`

#### Capabilities Limitadas
\`\`\`yaml
# docker-compose.security.yml
services:
  app:
    cap_drop:
      - ALL
    cap_add:
      - NET_BIND_SERVICE
    security_opt:
      - no-new-privileges:true
\`\`\`

#### Read-Only Filesystem
\`\`\`yaml
services:
  app:
    read_only: true
    tmpfs:
      - /tmp:noexec,nosuid,size=100m
\`\`\`

### 2. Segurança de Banco de Dados

#### Usuário Dedicado com Privilégios Limitados
\`\`\`sql
-- init-scripts/01-init-user.sql
CREATE USER appuser WITH PASSWORD 'secure_password';
GRANT CONNECT ON DATABASE taskdb TO appuser;
GRANT USAGE ON SCHEMA public TO appuser;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO appuser;
\`\`\`

#### Configurações de Segurança PostgreSQL
\`\`\`yaml
services:
  postgres:
    command: >
      postgres
      -c shared_preload_libraries=pg_stat_statements
      -c log_statement=all
      -c log_connections=on
      -c log_disconnections=on
\`\`\`

### 3. Segurança de Rede

#### Rede Isolada
\`\`\`yaml
networks:
  app-network:
    driver: bridge
    name: task-manager-network
    ipam:
      config:
        - subnet: 172.20.0.0/16
\`\`\`

#### Portas Não Expostas
\`\`\`yaml
services:
  postgres:
    # Database não exposta ao host
    # ports:
    #   - "5432:5432"  # Comentado para segurança
\`\`\`

### 4. Gerenciamento de Secrets

#### Variáveis de Ambiente
\`\`\`bash
# .env (não versionado)
POSTGRES_PASSWORD=secure_random_password_here
DB_PASSWORD=another_secure_password
\`\`\`

#### Criptografia de Arquivos Sensíveis
\`\`\`bash
# Criptografar arquivo .env
gpg --symmetric --cipher-algo AES256 --output .env.enc .env

# Descriptografar
gpg --decrypt --output .env .env.enc
\`\`\`

## 🔐 Configuração de Segurança Avançada

### 1. Hardening de Container

\`\`\`yaml
# docker-compose.security.yml - Configuração completa
version: '3.8'

services:
  app:
    # Filesystem read-only
    read_only: true
    
    # Temporary filesystems
    tmpfs:
      - /tmp:noexec,nosuid,size=100m
    
    # Drop all capabilities
    cap_drop:
      - ALL
    
    # Add only necessary capabilities
    cap_add:
      - NET_BIND_SERVICE
    
    # Security options
    security_opt:
      - no-new-privileges:true
      - apparmor:docker-default
    
    # Resource limits
    deploy:
      resources:
        limits:
          memory: 512M
          cpus: '0.5'
    
    # Health check
    healthcheck:
      test: ["CMD", "node", "-e", "require('http').get('http://localhost:3000/health')"]
      interval: 30s
      timeout: 10s
      retries: 3
      start_period: 40s
\`\`\`

### 2. Configuração de Firewall

\`\`\`bash
#!/bin/bash
# firewall-setup.sh

# Configurar UFW (Ubuntu Firewall)
sudo ufw --force reset
sudo ufw default deny incoming
sudo ufw default allow outgoing

# Permitir SSH (ajustar porta se necessário)
sudo ufw allow 22/tcp

# Permitir aplicação
sudo ufw allow 3000/tcp

# Permitir HTTPS/HTTP se usando proxy reverso
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp

# Habilitar firewall
sudo ufw --force enable

# Mostrar status
sudo ufw status verbose
\`\`\`

### 3. Monitoramento de Segurança

#### Logs de Auditoria
\`\`\`yaml
services:
  app:
    logging:
      driver: "json-file"
      options:
        max-size: "10m"
        max-file: "3"
        labels: "service=taskmanager"
\`\`\`

#### Monitoramento de Integridade
\`\`\`bash
#!/bin/bash
# security-monitor.sh

# Verificar alterações em arquivos críticos
find /opt/taskmanager -name "*.js" -o -name "*.json" -o -name "*.yml" | \
  xargs md5sum > /tmp/current_checksums.txt

if [ -f /opt/checksums.txt ]; then
    if ! diff /opt/checksums.txt /tmp/current_checksums.txt > /dev/null; then
        echo "ALERT: File integrity check failed!" | logger -t security-monitor
    fi
fi

cp /tmp/current_checksums.txt /opt/checksums.txt
\`\`\`

## 🚨 Detecção de Ameaças

### 1. Fail2Ban para Proteção contra Brute Force

\`\`\`ini
# /etc/fail2ban/jail.local
[taskmanager]
enabled = true
port = 3000
filter = taskmanager
logpath = /var/log/taskmanager/access.log
maxretry = 5
bantime = 3600
findtime = 600
\`\`\`

### 2. Rate Limiting na Aplicação

\`\`\`javascript
// app.js - Rate limiting
const rateLimit = require('express-rate-limit');

const limiter = rateLimit({
  windowMs: 15 * 60 * 1000, // 15 minutos
  max: 100, // máximo 100 requests por IP
  message: 'Too many requests from this IP',
  standardHeaders: true,
  legacyHeaders: false,
});

app.use('/api/', limiter);
\`\`\`

## 🔍 Auditoria de Segurança

### 1. Script de Auditoria Automatizada

\`\`\`bash
#!/bin/bash
# security-audit.sh

echo "=== AUDITORIA DE SEGURANÇA TASK MANAGER ==="
echo "Data: $(date)"
echo ""

# 1. Verificar permissões de arquivos
echo "1. Verificando permissões de arquivos..."
find . -name ".env*" -exec ls -la {} \;
echo ""

# 2. Verificar containers em execução
echo "2. Containers em execução:"
docker ps --format "table {{.Names}}\t{{.Image}}\t{{.Status}}"
echo ""

# 3. Verificar configurações de segurança
echo "3. Configurações de segurança dos containers:"
for container in $(docker ps --format "{{.Names}}"); do
    echo "Container: $container"
    docker inspect $container --format '{{.HostConfig.SecurityOpt}}'
    docker inspect $container --format '{{.HostConfig.CapDrop}}'
    echo ""
done

# 4. Verificar vulnerabilidades conhecidas
echo "4. Verificando vulnerabilidades (se Trivy estiver instalado):"
if command -v trivy >/dev/null 2>&1; then
    trivy image --severity HIGH,CRITICAL node:18-alpine
    trivy image --severity HIGH,CRITICAL postgres:15-alpine
else
    echo "Trivy não instalado. Instale com: curl -sfL https://raw.githubusercontent.com/aquasecurity/trivy/main/contrib/install.sh | sh -s -- -b /usr/local/bin"
fi
echo ""

# 5. Verificar logs de segurança
echo "5. Últimas entradas de log de segurança:"
docker-compose logs --tail=10 app | grep -i "error\|fail\|unauthorized" || echo "Nenhum erro de segurança encontrado"
echo ""

# 6. Verificar conexões de rede
echo "6. Conexões de rede ativas:"
docker network ls | grep task-manager
echo ""

# 7. Verificar uso de recursos
echo "7. Uso de recursos:"
docker stats --no-stream --format "table {{.Container}}\t{{.CPUPerc}}\t{{.MemUsage}}"
echo ""

echo "=== FIM DA AUDITORIA ==="
\`\`\`

### 2. Checklist de Segurança

\`\`\`markdown
## Checklist de Segurança - Task Manager

### Configuração Inicial
- [ ] Senhas fortes geradas para todos os serviços
- [ ] Arquivo .env com permissões 600
- [ ] .env adicionado ao .gitignore
- [ ] Usuário não-root configurado nos containers
- [ ] Capabilities desnecessárias removidas

### Rede e Conectividade
- [ ] Rede customizada configurada
- [ ] Portas desnecessárias não expostas
- [ ] Firewall configurado adequadamente
- [ ] Rate limiting implementado

### Banco de Dados
- [ ] Usuário dedicado criado com privilégios mínimos
- [ ] Senha do usuário root alterada
- [ ] Logs de auditoria habilitados
- [ ] Backup automatizado configurado

### Monitoramento
- [ ] Health checks configurados
- [ ] Logs centralizados
- [ ] Alertas de segurança configurados
- [ ] Monitoramento de integridade de arquivos

### Atualizações
- [ ] Imagens base atualizadas regularmente
- [ ] Dependências Node.js atualizadas
- [ ] Sistema operacional do host atualizado
- [ ] Patches de segurança aplicados

### Backup e Recuperação
- [ ] Estratégia de backup implementada
- [ ] Testes de recuperação realizados
- [ ] Backups armazenados de forma segura
- [ ] Plano de continuidade de negócios documentado
\`\`\`

## 🛠️ Ferramentas de Segurança Recomendadas

### 1. Análise de Vulnerabilidades

\`\`\`bash
# Instalar Trivy
curl -sfL https://raw.githubusercontent.com/aquasecurity/trivy/main/contrib/install.sh | sh -s -- -b /usr/local/bin

# Escanear imagens
trivy image node:18-alpine
trivy image postgres:15-alpine

# Escanear filesystem
trivy fs .
\`\`\`

### 2. Docker Bench Security

\`\`\`bash
# Executar Docker Bench Security
docker run --rm --net host --pid host --userns host --cap-add audit_control \
    -e DOCKER_CONTENT_TRUST=$DOCKER_CONTENT_TRUST \
    -v /etc:/etc:ro \
    -v /usr/bin/containerd:/usr/bin/containerd:ro \
    -v /usr/bin/runc:/usr/bin/runc:ro \
    -v /usr/lib/systemd:/usr/lib/systemd:ro \
    -v /var/lib:/var/lib:ro \
    -v /var/run/docker.sock:/var/run/docker.sock:ro \
    --label docker_bench_security \
    docker/docker-bench-security
\`\`\`

### 3. OWASP ZAP para Testes de Penetração

\`\`\`bash
# Executar OWASP ZAP
docker run -t owasp/zap2docker-stable zap-baseline.py -t http://localhost:3000
\`\`\`

## 📋 Procedimentos de Resposta a Incidentes

### 1. Detecção de Comprometimento

\`\`\`bash
#!/bin/bash
# incident-response.sh

echo "INICIANDO PROCEDIMENTO DE RESPOSTA A INCIDENTES"

# 1. Isolar containers comprometidos
echo "1. Isolando containers..."
docker network disconnect task-manager-network task-manager-app

# 2. Capturar logs
echo "2. Capturando logs..."
mkdir -p /tmp/incident-$(date +%Y%m%d_%H%M%S)
docker-compose logs > /tmp/incident-$(date +%Y%m%d_%H%M%S)/docker-logs.txt

# 3. Criar snapshot dos volumes
echo "3. Criando snapshot dos dados..."
docker run --rm -v task_manager_postgres_data:/data -v /tmp:/backup alpine tar czf /backup/incident-data-$(date +%Y%m%d_%H%M%S).tar.gz -C /data .

# 4. Notificar administradores
echo "4. Enviando notificação..."
echo "Possível comprometimento detectado em $(date)" | mail -s "SECURITY ALERT - Task Manager" admin@company.com

echo "PROCEDIMENTO CONCLUÍDO"
\`\`\`

### 2. Recuperação

\`\`\`bash
#!/bin/bash
# recovery.sh

echo "INICIANDO PROCEDIMENTO DE RECUPERAÇÃO"

# 1. Parar todos os serviços
docker-compose down

# 2. Remover containers comprometidos
docker container prune -f

# 3. Reconstruir imagens
docker-compose build --no-cache

# 4. Restaurar dados limpos
./scripts/setup-volumes.sh restore backups/clean-backup.sql

# 5. Reiniciar com configuração de segurança
docker-compose -f docker-compose.yml -f docker-compose.security.yml up -d

echo "RECUPERAÇÃO CONCLUÍDA"
\`\`\`

## 📚 Recursos Adicionais

### Documentação de Referência
- [OWASP Container Security](https://owasp.org/www-project-container-security/)
- [Docker Security Best Practices](https://docs.docker.com/engine/security/)
- [PostgreSQL Security](https://www.postgresql.org/docs/current/security.html)

### Treinamento de Segurança
- Princípios de segurança em containers
- Gerenciamento seguro de secrets
- Resposta a incidentes de segurança
- Auditoria e compliance

---

**Mantenha este documento atualizado e revise regularmente as práticas de segurança implementadas.**
