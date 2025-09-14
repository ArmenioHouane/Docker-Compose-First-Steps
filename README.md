# Task Manager - Docker Compose Challenge

Uma aplicação completa de gerenciamento de tarefas construída com Node.js, PostgreSQL e Docker Compose, implementando as melhores práticas de segurança e containerização.

## 📋 Índice

- [Visão Geral](#visão-geral)
- [Arquitetura](#arquitetura)
- [Pré-requisitos](#pré-requisitos)
- [Instalação e Configuração](#instalação-e-configuração)
- [Uso](#uso)
- [Segurança](#segurança)
- [Monitoramento](#monitoramento)
- [Backup e Recuperação](#backup-e-recuperação)
- [Desenvolvimento](#desenvolvimento)
- [Solução de Problemas](#solução-de-problemas)
- [Contribuição](#contribuição)

## 🎯 Visão Geral

Este projeto implementa um ambiente multi-container completo para uma aplicação de gerenciamento de tarefas, atendendo aos seguintes requisitos:

- ✅ **Dockerfile multi-estágio** com imagens Alpine para otimização
- ✅ **Docker Compose** com aplicação e banco de dados PostgreSQL
- ✅ **Volumes persistentes** para dados do banco
- ✅ **Rede customizada** para isolamento de containers
- ✅ **Variáveis de ambiente** para configuração flexível
- ✅ **Segurança implementada** com usuário não-root no banco
- ✅ **Documentação completa** com instruções detalhadas

### Funcionalidades

- Interface web para gerenciamento de tarefas
- API RESTful para operações CRUD
- Persistência de dados com PostgreSQL
- Interface de administração com pgAdmin
- Monitoramento de saúde dos containers
- Scripts de automação para gerenciamento

## 🏗️ Arquitetura

\`\`\`
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│   Task Manager  │    │   PostgreSQL    │    │     pgAdmin     │
│   (Node.js)     │◄──►│   Database      │    │   (Optional)    │
│   Port: 3000    │    │   Port: 5432    │    │   Port: 8080    │
└─────────────────┘    └─────────────────┘    └─────────────────┘
         │                       │                       │
         └───────────────────────┼───────────────────────┘
                                 │
                    ┌─────────────────┐
                    │  Custom Network │
                    │ task-manager-   │
                    │    network      │
                    └─────────────────┘
\`\`\`

### Componentes

1. **Aplicação Node.js**: Interface web e API REST
2. **PostgreSQL**: Banco de dados principal com usuário dedicado
3. **pgAdmin**: Interface de administração (desenvolvimento)
4. **Volumes**: Persistência de dados
5. **Rede customizada**: Isolamento e comunicação segura

## 🔧 Pré-requisitos

- Docker Engine 20.10+
- Docker Compose 2.0+
- Git
- 4GB RAM disponível
- 10GB espaço em disco

### Verificação dos Pré-requisitos

\`\`\`bash
# Verificar versões
docker --version
docker-compose --version

# Verificar se Docker está rodando
docker info

# Verificar recursos disponíveis
docker system df
\`\`\`

## 🚀 Instalação e Configuração

### 1. Clone o Repositório

\`\`\`bash
git clone <repository-url>
cd docker-challenge
\`\`\`

### 2. Configuração de Segurança

Execute o script de configuração de segurança:

\`\`\`bash
chmod +x scripts/security-setup.sh
./scripts/security-setup.sh
\`\`\`

Este script irá:
- Criar arquivo `.env` com senhas seguras
- Configurar permissões adequadas
- Validar variáveis de ambiente
- Criar configurações de segurança

### 3. Configuração Manual (Opcional)

Se preferir configurar manualmente:

\`\`\`bash
# Copiar arquivo de exemplo
cp .env.example .env

# Editar variáveis de ambiente
nano .env
\`\`\`

**Variáveis importantes:**
\`\`\`env
# Configuração da aplicação
NODE_ENV=production
APP_PORT=3000

# Configuração do banco de dados
POSTGRES_DB=taskdb
POSTGRES_USER=postgres
POSTGRES_PASSWORD=sua_senha_segura_aqui

# Usuário da aplicação (criado automaticamente)
DB_USER=appuser
DB_PASSWORD=senha_app_segura_aqui

# pgAdmin (desenvolvimento)
PGADMIN_EMAIL=admin@example.com
PGADMIN_PASSWORD=senha_admin_segura
PGADMIN_PORT=8080
\`\`\`

### 4. Construir e Iniciar os Containers

\`\`\`bash
# Construir imagens
docker-compose build

# Iniciar serviços
docker-compose up -d

# Verificar status
docker-compose ps
\`\`\`

### 5. Verificar Instalação

\`\`\`bash
# Testar conectividade
./scripts/network-diagnostics.sh

# Verificar logs
docker-compose logs -f app
\`\`\`

## 🎮 Uso

### Acessar a Aplicação

- **Interface Web**: http://localhost:3000
- **API Health Check**: http://localhost:3000/health
- **pgAdmin** (desenvolvimento): http://localhost:8080

### Comandos Básicos

\`\`\`bash
# Iniciar serviços
docker-compose up -d

# Parar serviços
docker-compose down

# Ver logs
docker-compose logs -f [service_name]

# Reiniciar serviço específico
docker-compose restart app

# Executar comando no container
docker-compose exec app sh
\`\`\`

### API Endpoints

| Método | Endpoint | Descrição |
|--------|----------|-----------|
| GET | `/` | Interface web |
| GET | `/health` | Status da aplicação |
| GET | `/api/tasks` | Listar tarefas |
| POST | `/api/tasks` | Criar tarefa |
| PUT | `/api/tasks/:id` | Atualizar tarefa |
| DELETE | `/api/tasks/:id` | Deletar tarefa |

### Exemplo de Uso da API

\`\`\`bash
# Listar tarefas
curl http://localhost:3000/api/tasks

# Criar nova tarefa
curl -X POST http://localhost:3000/api/tasks \
  -H "Content-Type: application/json" \
  -d '{"title":"Nova Tarefa","description":"Descrição da tarefa"}'

# Atualizar tarefa
curl -X PUT http://localhost:3000/api/tasks/1 \
  -H "Content-Type: application/json" \
  -d '{"completed":true}'
\`\`\`

## 🔒 Segurança

### Medidas Implementadas

1. **Usuário não-root no banco**: Usuário `appuser` com privilégios limitados
2. **Senhas seguras**: Geração automática de senhas fortes
3. **Isolamento de rede**: Rede customizada para containers
4. **Variáveis de ambiente**: Configuração sensível fora do código
5. **Imagens Alpine**: Superfície de ataque reduzida
6. **Multi-stage build**: Imagens otimizadas

### Configuração de Segurança Avançada

Para ambientes de produção, use a configuração de segurança:

\`\`\`bash
# Usar override de segurança
docker-compose -f docker-compose.yml -f docker-compose.security.yml up -d
\`\`\`

### Gerenciamento de Senhas

\`\`\`bash
# Gerar novas senhas
./scripts/security-setup.sh passwords

# Validar configuração
./scripts/security-setup.sh validate

# Auditoria de segurança
./scripts/security-setup.sh audit
\`\`\`

## 📊 Monitoramento

### Health Checks

Os containers incluem health checks automáticos:

\`\`\`bash
# Verificar status de saúde
docker-compose ps

# Detalhes do health check
docker inspect task-manager-app --format='{{.State.Health}}'
\`\`\`

### Logs

\`\`\`bash
# Logs em tempo real
docker-compose logs -f

# Logs de serviço específico
docker-compose logs -f app

# Logs com timestamp
docker-compose logs -t app
\`\`\`

### Diagnósticos de Rede

\`\`\`bash
# Executar diagnósticos completos
./scripts/network-diagnostics.sh

# Testar conectividade específica
./scripts/network-diagnostics.sh connectivity

# Verificar portas
./scripts/network-diagnostics.sh ports
\`\`\`

## 💾 Backup e Recuperação

### Backup Automático

\`\`\`bash
# Criar backup do banco
./scripts/setup-volumes.sh backup

# Listar backups
ls -la backups/
\`\`\`

### Recuperação

\`\`\`bash
# Restaurar do backup
./scripts/setup-volumes.sh restore backups/postgres_backup_20231201_120000.sql
\`\`\`

### Gerenciamento de Volumes

\`\`\`bash
# Listar volumes
./scripts/setup-volumes.sh list

# Inspecionar volumes
./scripts/setup-volumes.sh inspect

# Verificar uso de espaço
./scripts/setup-volumes.sh usage
\`\`\`

## 🛠️ Desenvolvimento

### Ambiente de Desenvolvimento

\`\`\`bash
# Criar configuração de desenvolvimento
./scripts/env-manager.sh create development

# Alternar para desenvolvimento
./scripts/env-manager.sh switch development

# Iniciar com pgAdmin
docker-compose --profile development up -d
\`\`\`

### Estrutura do Projeto

\`\`\`
docker-challenge/
├── app.js                      # Aplicação Node.js principal
├── package.json               # Dependências Node.js
├── Dockerfile                 # Multi-stage Dockerfile
├── docker-compose.yml         # Configuração principal
├── docker-compose.security.yml # Override de segurança
├── .env.example              # Exemplo de variáveis
├── .env                      # Variáveis de ambiente (não versionado)
├── .gitignore               # Arquivos ignorados pelo Git
├── init-scripts/            # Scripts de inicialização do banco
│   ├── 01-init-user.sql    # Criação do usuário da aplicação
│   └── 02-create-tables.sql # Criação das tabelas
├── scripts/                 # Scripts de automação
│   ├── security-setup.sh   # Configuração de segurança
│   ├── setup-volumes.sh    # Gerenciamento de volumes
│   ├── network-diagnostics.sh # Diagnósticos de rede
│   └── env-manager.sh      # Gerenciamento de ambientes
└── README.md               # Esta documentação
\`\`\`

### Desenvolvimento Local

\`\`\`bash
# Instalar dependências localmente (opcional)
npm install

# Executar em modo desenvolvimento
npm run dev

# Executar testes (se implementados)
npm test
\`\`\`

## 🔍 Solução de Problemas

### Problemas Comuns

#### 1. Container não inicia

\`\`\`bash
# Verificar logs
docker-compose logs app

# Verificar configuração
./scripts/security-setup.sh validate

# Reconstruir imagem
docker-compose build --no-cache app
\`\`\`

#### 2. Erro de conexão com banco

\`\`\`bash
# Verificar status do PostgreSQL
docker-compose logs postgres

# Testar conectividade
./scripts/network-diagnostics.sh connectivity

# Verificar variáveis de ambiente
docker-compose exec app env | grep DB_
\`\`\`

#### 3. Problemas de permissão

\`\`\`bash
# Corrigir permissões
./scripts/security-setup.sh permissions

# Verificar usuário do container
docker-compose exec app whoami
\`\`\`

#### 4. Volumes não persistem dados

\`\`\`bash
# Verificar volumes
./scripts/setup-volumes.sh list

# Inspecionar volume
./scripts/setup-volumes.sh inspect

# Recriar volumes
docker-compose down -v
docker-compose up -d
\`\`\`

### Comandos de Diagnóstico

\`\`\`bash
# Status completo do sistema
docker system info

# Uso de recursos
docker stats

# Diagnóstico completo
./scripts/network-diagnostics.sh all

# Verificar configuração de segurança
./scripts/security-setup.sh audit
\`\`\`

### Logs Detalhados

\`\`\`bash
# Habilitar logs debug
echo "LOG_LEVEL=debug" >> .env
docker-compose restart app

# Logs do PostgreSQL
docker-compose exec postgres tail -f /var/log/postgresql/postgresql.log
\`\`\`

## 🤝 Contribuição

### Como Contribuir

1. Fork o projeto
2. Crie uma branch para sua feature (`git checkout -b feature/AmazingFeature`)
3. Commit suas mudanças (`git commit -m 'Add some AmazingFeature'`)
4. Push para a branch (`git push origin feature/AmazingFeature`)
5. Abra um Pull Request

### Padrões de Código

- Use ESLint para JavaScript
- Siga as convenções de nomenclatura
- Documente mudanças no README
- Inclua testes quando aplicável

### Reportar Problemas

Ao reportar problemas, inclua:

- Versão do Docker e Docker Compose
- Sistema operacional
- Logs relevantes
- Passos para reproduzir

## 📄 Licença

Este projeto está licenciado sob a Licença MIT - veja o arquivo [LICENSE](LICENSE) para detalhes.

## 🙏 Agradecimentos

- Comunidade Docker pela documentação
- Equipe PostgreSQL pelas melhores práticas
- Contribuidores do projeto

---

## 📞 Suporte

Para suporte adicional:

- Abra uma issue no GitHub
- Consulte a documentação oficial do Docker
- Verifique os logs com os scripts de diagnóstico

**Desenvolvido com ❤️ para o Desafio Docker Compose**
