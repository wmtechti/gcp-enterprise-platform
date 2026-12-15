# GCP Enterprise Platform (Fase 3)

Plataforma web de **Service Desk / gestão de chamados** demonstrando uma stack completa em nuvem Google Cloud: API .NET 8, frontend React 19 + Vite, PostgreSQL, containerização Docker, infraestrutura declarativa com Terraform e CI/CD com GitHub Actions.

Projeto de portfólio multi-cloud de Waldemar Maldonado (`wmtechti`), Fase 3 GCP, construída em 4 sub-atividades: scaffold/governança, núcleo Service Desk + Docker, Terraform GCP (Cloud Run/Artifact Registry) e GitHub Actions + este README. A Fase 1 (Azure) está em `azure-enterprise-platform` e a Fase 2 (AWS) em `aws-enterprise-platform`, servindo de referência de formato.

**Status honesto:** código e pipelines prontos e validados localmente (`dotnet test`, `npm run build`, `docker compose` com `/health` 200, Terraform `fmt`/`validate`). **Nenhum `terraform apply`, deploy ou recurso real foi executado em nenhuma das três clouds** — o primeiro apply/deploy depende do bootstrap GCP e de decisão/custo do Waldemar (ver "Status").

## Escopo e Contexto

- **Escopo/Objetivo:** plataforma corporativa de Service Desk (abertura, acompanhamento e histórico de chamados, anexos e autenticação JWT) como referência de arquitetura GCP — provisionável de forma reproduzível com Terraform, sem nenhum segredo no código (repo **público**: zero segredo, zero project-id real).
- **Contexto/Utilidade/Necessidade:** demonstrar, de ponta a ponta, o caminho "código → container → Artifact Registry → Cloud Run, gerenciado por IaC" com segredos via Secret Manager e pipelines manuais para infra/destroy — terceiro espelho (GCP) das Fases 1 Azure e 2 AWS do portfólio multi-cloud, base reutilizável para estimar/justificar migração entre nuvens.
- **Stack utilizada:** .NET 8 (EF Core + Npgsql, Swagger/OpenAPI, JWT), React 19 + Vite 8 + TypeScript (nginx), PostgreSQL 16, Docker/Docker Compose, Terraform `>= 1.9` (provedor `hashicorp/google ~> 6.0`, lock 6.50.0), GitHub Actions, GCP (Cloud Run v2 scale-to-zero, Artifact Registry, Secret Manager, Cloud Storage/GCS, Cloud Monitoring — uptime check + alert policy; Cloud SQL PostgreSQL 16 condicional).
- **Banco de dados:** PostgreSQL — toggle `enable_managed_db`: `false` (padrão demo, custo mínimo) usa um banco **externo** cuja connection string vai para o **Secret Manager** (secret `external-database-url`, lida pelo backend via service account dedicada `servicedesk-backend`); `true` cria um **Cloud SQL PostgreSQL 16** gerenciado (`POSTGRES_16`, tier `db-f1-micro`) e monta a connection string a partir dele. Localmente, `docker compose` sobe um `postgres:16-alpine`.
- **Público-alvo:** demonstração educacional e portfólio multi-cloud — equipes de TI/suporte que precisam registrar e acompanhar chamados; avaliadores técnicos (revisão de arquitetura, IaC e CI/CD GCP).

## Arquitetura

```mermaid
flowchart LR
    User["Usuário (browser)"] --> FE["Cloud Run frontend<br/>servicedesk-frontend :80 (nginx)"]
    User --> BE["Cloud Run backend<br/>servicedesk-backend :8080"]
    GHA["GitHub Actions<br/>ci / infra-apply / deploy"] -->|"push de imagens"| AR["Artifact Registry (Docker)<br/>repo servicedesk<br/>servicedesk-backend / servicedesk-frontend"]
    AR -->|"pull"| BE
    AR -->|"pull"| FE
    SM["Secret Manager<br/>external-database-url + jwt-secret"] -->|"secret_key_ref latest<br/>service account backend"| BE
    BE --> GCS[("Cloud Storage/GCS<br/>bucket de anexos")]
    BE --> PG{"PostgreSQL"}
    PG -.->|"enable_managed_db=false<br/>connection string externa"| ExtDB[("Banco externo")]
    PG -.->|"enable_managed_db=true"| SQL[("Cloud SQL PostgreSQL 16<br/>condicional")]
    MON["Cloud Monitoring<br/>uptime check /health + alert policy"] -->|"checagem 5 min"| BE
    FE -.->|"VITE_API_BASE_URL = URL do backend<br/>(build-time, ver deploy.yml)"| BE
```

Fluxo resumido: o **frontend** (nginx no Cloud Run) serve o build Vite; o **backend** .NET roda no Cloud Run (porta 8080, scale-to-zero — `min_instance_count=0`, `max_instance_count=1` por padrão) a partir da imagem `servicedesk-backend` no **Artifact Registry**; a connection string e o segredo JWT chegam via **Secret Manager** (`secret_key_ref` com a service account dedicada do backend, acesso mínimo `secretAccessor` só aos dois secrets); anexos vão para o bucket **GCS**; o banco é **externo** por padrão ou **Cloud SQL** com `enable_managed_db=true`; o **Monitoring** faz uptime check em `/health` (a cada 5 min) com alert policy mínima. O GitHub Actions publica as imagens e atualiza os dois serviços Cloud Run.

Detalhe: variáveis/outputs em `infra/terraform/variables.tf` e `outputs.tf`; imagens construídas em `main.tf` como `<region>-docker.pkg.dev/<project>/<repo>/servicedesk-backend:<tag>` e `.../servicedesk-frontend:<tag>` (um único repositório Docker `servicedesk` — ver caveat na seção Terraform).

## Comparativo Multi-Cloud — Azure × AWS × GCP

Síntese fiel das Fases 1–3 (READMEs dos repos `azure-enterprise-platform` e `aws-enterprise-platform` + este). **Nenhuma das três fases teve apply/deploy real**: tudo foi validado localmente (`dotnet test`, `npm run build`, `docker compose`, Terraform `fmt`/`validate`) e, a partir desta fase, também pelo CI no GitHub.

| Dimensão | Azure (Fase 1) | AWS (Fase 2) | GCP (Fase 3) |
|---|---|---|---|
| Compute | Linux Web App (backend :8080); frontend sem Web App própria (imagem só no registry) | ECS Fargate atrás de ALB público :80 (backend :8080); frontend sem service próprio (imagem só no registry) | **Cloud Run v2 nos dois serviços** (backend :8080, frontend/nginx :80), scale-to-zero (`min=0`, `max=1`) |
| Registry de imagens | ACR (`acr...azurecr.io`, repos `servicedesk-backend`/`-frontend`, admin enabled) | ECR (repo backend criado pelo Terraform; repo frontend é pendência manual) | Artifact Registry Docker (**um único repo** `servicedesk`, imagens `servicedesk-backend`/`servicedesk-frontend` como nomes distintos) |
| Storage de anexos | Storage Account + container `attachments` | Bucket S3 `attachments` (versioning + public access block) | Bucket GCS `<project>-servicedesk-attachments` (uniform access, public access prevention enforced, versioning) |
| Secrets | Key Vault (secret `external-database-url`; referência `@Microsoft.KeyVault` via managed identity) | Secrets Manager (`database-url`, `jwt-secret`; `valueFrom` via execution role) | Secret Manager (`external-database-url`, `jwt-secret`; `secret_key_ref` `latest` via service account dedicada do backend) |
| DB gerenciado (condicional) | Flexible Server PostgreSQL 16/B1ms, firewall `0.0.0.0-0.0.0.0` (só dev) | RDS PostgreSQL 16 `db.t4g.micro`, não-público, SG só do ECS | Cloud SQL PostgreSQL 16 (`POSTGRES_16`, `db-f1-micro`), público atrás de regra `0.0.0.0/0` (TODO restringir antes de uso não-dev) |
| DB por padrão | Externo via Key Vault (`enable_managed_db=false`) | Externo via Secrets Manager (`enable_managed_db=false`) | Externo via Secret Manager (`enable_managed_db=false`); há um caveat de wiring descrito em "Terraform" |
| Monitoramento | Log Analytics + Application Insights | CloudWatch Logs (`/ecs/servicedesk-aws`) | Cloud Monitoring: uptime check `/health` (5 min) + alert policy mínima (sem canal de notificação) |
| State do Terraform | Backend `azurerm` parcial → `-backend-config` (RG/storage/container/key) | Backend S3 **comentado** no `versions.tf`; `-backend-config` se `TF_BACKEND_BUCKET` setado, senão `-backend=false` | Backend `gcs` parcial → `-backend-config="bucket=..."` se `TFSTATE_BUCKET` setado, senão `-backend=false` |
| Auth CI → cloud | Service principal JSON (`AZURE_CREDENTIALS` + `AZURE_SUBSCRIPTION_ID`) | OIDC preferido (`AWS_OIDC_ROLE_ARN`) ou chaves de IAM user (fallback) | **Workload Identity Federation** preferida (`GCP_WORKLOAD_IDENTITY_PROVIDER` + `GCP_SERVICE_ACCOUNT`) ou chave JSON de SA (`GCP_SA_KEY`, fallback) |
| Deploy | Push ACR + `az webapp config container set` + restart + smoke `/health`; frontend sem runtime | Push ECR + nova revision ECS + update service + wait stable + smoke no ALB; frontend sem runtime | Push Artifact Registry + `gcloud run deploy` nos **dois** serviços + smoke `/health` no backend |

## Estrutura do repositório

```
.
├── backend/                 # .NET 8 — ServiceDesk.sln (Api/Core/Infrastructure/Tests, 15 testes xUnit)
│   └── Dockerfile           # build context ./backend (multi-stage sdk:8.0 → aspnet:8.0, porta 8080)
├── frontend/                # React 19 + Vite 8 + TS (build: tsc -b && vite build)
│   └── Dockerfile           # build context ./frontend (node:22-alpine → nginx, EXPOSE 80; ARG VITE_API_BASE_URL)
├── infra/terraform/         # Terraform GCP (google ~> 6.0) — ver "Terraform" abaixo
├── .github/workflows/       # ci.yml, infra-apply.yml, infra-destroy.yml, deploy.yml
├── docker-compose.yml       # db (postgres:16-alpine) + backend (:5000) + frontend (:5173) locais
├── .env.example             # template de variáveis (nunca commitar .env real)
├── PENDENCIAS.md            # checklist de pendências do repo
├── DIARIO_DESENVOLVIMENTO.md
└── AUTORIA_IA.md
```

## Rodar local

Pré-requisitos: Docker (com Compose v2). Nenhum SDK .NET/Node na máquina é necessário — testes/builds abaixo usam imagens Docker oficiais.

```sh
cp .env.example .env        # ajuste senhas/JWT se quiser (os defaults do compose já funcionam)
docker compose up --build -d
curl http://localhost:5000/health   # backend (200 Healthy; :8080 no container)
# frontend: http://localhost:5173/  (rotas /tickets e /login são placeholders)
docker compose down
```

Serviços: PostgreSQL 16 (`${DB_PORT:-5432}`, volume `pgdata`), backend em `http://localhost:5000` (`:8080` no container; `/health` responde 200), frontend nginx em `http://localhost:5173` (buildado com `VITE_API_BASE_URL=http://localhost:5000`).

Alternativas sem Docker (ou via imagens oficiais):

```sh
# Backend — testes usam EF Core InMemory, sem banco
dotnet restore backend/ServiceDesk.sln
dotnet build -c Release backend/ServiceDesk.sln
dotnet test -c Release backend/ServiceDesk.sln     # 15 testes

# Sem SDK local (imagem oficial):
docker run --rm -v "$PWD/backend:/src" -w /src mcr.microsoft.com/dotnet/sdk:8.0 \
  dotnet test ServiceDesk.sln

# Frontend (Node 22 — mesma major do frontend/Dockerfile; package.json não define "engines")
cd frontend && npm ci && npm run build            # sem script de testes
```

## Terraform

Código em `infra/terraform/` (provedor `hashicorp/google ~> 6.0`, lock `6.50.0`; backend `gcs` **parcial** — vazio no `main.tf`, suprido via `-backend-config`). Recursos: Artifact Registry (Docker), dois Cloud Run v2 scale-to-zero (backend 8080 com service account dedicada mínima; frontend 80 nginx), bucket GCS de anexos, Secret Manager (`external-database-url` + `jwt-secret` — shells sempre criados, `secret_version` só quando o valor é fornecido), uptime check + alert policy e Cloud SQL PostgreSQL 16 **condicional**.

**Validação sem credenciais (a mesma do CI):**

```sh
cd infra/terraform
terraform init -backend=false -input=false
terraform fmt -check -diff -recursive
terraform validate          # -> Success! The configuration is valid.
```

**Variáveis:** copie o template e ajuste os placeholders (arquivo gitignored — nunca commitar valores reais):

```sh
cp terraform.tfvars.example terraform.tfvars
# gcp_project_id = "your-gcp-project-id"   (variável TF_VAR_gcp_project_id)
# gcp_region     = "southamerica-east1"    (variável TF_VAR_gcp_region)
```

- **`enable_managed_db=false` (padrão, custo mínimo):** nenhum Cloud SQL é criado; o backend lê `ConnectionStrings__DefaultConnection` do secret `external-database-url`. ⚠️ **Caveat herdado da Sub-atividade 3 (documentado no código):** com `false` e `external_database_url` vazia, o Terraform cria apenas o *shell* do secret (sem `secret_version`) e a saída `connection_string_source` vira `external-secret-shell-empty-until-populated` — ou seja, o backend sobe **sem** connection string válida. Antes do primeiro uso real, forneça `TF_VAR_external_database_url` (via GitHub Secret no `infra-apply.yml` ou `gcloud secrets versions add`) **ou** ligue `enable_managed_db=true`.
- **`enable_managed_db=true`:** cria a instância Cloud SQL `POSTGRES_16` (tier `db-f1-micro`, disco 10 GB, `deletion_protection=false` por padrão na demo) e grava a connection string montada no mesmo secret `external-database-url`.
- **Segredos via variáveis sensíveis (nunca em arquivo commitado):** `TF_VAR_external_database_url`, `TF_VAR_jwt_secret` e `TF_VAR_db_password` (só quando `enable_managed_db=true`; sem default de propósito).
- **Uptime check:** `var.uptime_check_host` nasce placeholder (`example.com`); após o primeiro apply, aponte para o host do `output backend_url` (sem `https://`) via `TF_VAR_uptime_check_host` (Variable do GitHub, ver abaixo).
- **Outputs úteis:** `artifact_registry_repository_id`, `backend_url`, `frontend_url`, `storage_bucket_name`, `secret_manager_external_database_url_id`, `secret_manager_jwt_secret_id`, `backend_service_account_email`, `cloud_sql_instance_name`, `connection_string_source` (ver `outputs.tf`).
- **Um único repositório Artifact Registry:** `artifact_registry.tf` cria só o repo `servicedesk`; backend e frontend são imagens distintas (`servicedesk-backend`, `servicedesk-frontend`) **no mesmo repo** — o `deploy.yml` já assume isso (diferente da pendência de repo ECR do frontend na Fase 2 AWS). Nenhuma mudança de Terraform foi necessária nesta sub-atividade.
- **Nenhum `terraform plan`/`apply` real foi executado** nesta fase — só `fmt`/`validate` locais via Docker `hashicorp/terraform:1.9` (Sub-atividade 3) e CI. O primeiro apply depende do bootstrap abaixo + dos secrets (decisão/custo do Waldemar).

### Bootstrap do remote state (uma vez, antes do primeiro apply compartilhado)

O bucket GCS de state precisa existir **antes** do primeiro `terraform init` com backend (chicken-and-egg, mesmo padrão das Fases 1–2):

```sh
gcloud storage buckets create gs://<TFSTATE_BUCKET> --project=your-gcp-project-id \
  --location=southamerica-east1 --uniform-bucket-level-access
# Anotar como Variable do GitHub: TFSTATE_BUCKET=<nome-globalmente-unico-do-bucket>
```

## GitHub Actions

| Workflow | Trigger | Objetivo |
|---|---|---|
| `ci.yml` | `push`/`pull_request` em `main` | Backend: `dotnet restore/build/test` Release (.NET 8, 15 testes InMemory). Frontend: `npm ci` + `npm run build` (Node 22, cache npm). Docker: build das duas imagens sem push. Terraform: `fmt -check -recursive`, `init -backend=false`, `validate`. Sem lint como gate, sem nenhuma credencial GCP. |
| `infra-apply.yml` | manual (`workflow_dispatch`) | Inputs `enable_managed_db` (bool), `apply` (bool, padrão `false` = só plan), `region` (opcional). `fmt`/`validate`/`plan` sempre; `apply` somente com `apply=true`, aplicando exatamente o plano salvo como artefato. Init com backend GCS se `vars.TFSTATE_BUCKET` estiver setado, senão `-backend=false` (com warning). Environment `production`. |
| `infra-destroy.yml` | manual (`workflow_dispatch`) | Exige digitar exatamente `destroy` no input `confirm` (falha cedo se diferente). `plan -destroy` + apply do plano. Mesmo auth/init do apply. Environment `production`. |
| `deploy.yml` | manual (`workflow_dispatch`) ou tag `v*` | Build + push backend/frontend ao Artifact Registry (tags `:<tag>` e `:latest`; tag = input, nome da tag `v*`, ou SHA curto do commit), `gcloud run deploy` nos dois Cloud Run services, smoke `GET /health`. O frontend é buildado **depois** do deploy do backend, com `VITE_API_BASE_URL` = URL do backend (ou `vars.VITE_API_BASE_URL` se setada). Pré-condição: `infra-apply.yml` já rodou ao menos uma vez. |

### Autenticação GCP nos workflows: Workload Identity Federation (preferido) ou chave SA (fallback)

Os três workflows manuais/deploy usam `google-github-actions/auth@v2` com `id-token: write`:

- **Preferido (WIF):** crie um Workload Identity Provider confiado no repo `wmtechti/gcp-enterprise-platform` e uma service account do GitHub com os papéis mínimos abaixo; cadastre o provider em **Variables → `GCP_WORKLOAD_IDENTITY_PROVIDER`** e a SA em **`GCP_SERVICE_ACCOUNT`**; deixe o secret `GCP_SA_KEY` vazio.
- **Fallback (chave):** crie uma chave JSON da service account do GitHub e cadastre em **Secrets → `GCP_SA_KEY`** (conteúdo completo do JSON); deixe as duas Variables de WIF vazias — o workflow cai automaticamente para a chave.

Configure **um** dos métodos. Nunca commitar chaves/IDs reais — este README usa só placeholders (`your-gcp-project-id`, `southamerica-east1`).

### Bootstrap GCP (uma vez, antes do primeiro apply/deploy real)

Passos numerados, sem nenhum valor real (substituir os placeholders pelos seus):

1. Criar (ou escolher) o projeto GCP e anotar o ID: `your-gcp-project-id`.
2. Habilitar as APIs: `artifactregistry.googleapis.com`, `run.googleapis.com`, `secretmanager.googleapis.com`, `storage.googleapis.com`, `monitoring.googleapis.com` — e `sqladmin.googleapis.com` **somente se** for usar `enable_managed_db=true`.
   ```sh
   gcloud services enable artifactregistry.googleapis.com run.googleapis.com \
     secretmanager.googleapis.com storage.googleapis.com monitoring.googleapis.com \
     --project=your-gcp-project-id
   ```
3. Criar o bucket GCS de state do Terraform (ver "Bootstrap do remote state" acima) e anotar como Variable `TFSTATE_BUCKET`.
4. Criar a infra de autenticação do GitHub Actions — **WIF (preferido):**
   ```sh
   # Service account do GitHub com papéis mínimos do projeto (ajustar ao escopo real):
   gcloud iam service-accounts create github-actions-gcp-enterprise-platform \
     --project=your-gcp-project-id \
     --display-name="GitHub Actions (gcp-enterprise-platform)"
   # Papéis mínimos sugeridos (revisar antes de conceder): Cloud Run Admin,
   # Artifact Registry Writer/Admin do repo, Secret Manager Admin (secrets da app),
   # Storage Admin (só o bucket de state/anexos se possível), Monitoring Editor,
   # Cloud SQL Admin (só com enable_managed_db=true), Service Account User (impersonar
   # a SA do backend no apply). Concessão ampla demais = risco — restringir por recurso.
   # Workload Identity Pool + Provider confiando no sub/owner/repo deste repositório:
   gcloud iam workload-identity-pools create github-pool --project=your-gcp-project-id --location=global
   gcloud iam workload-identity-pools providers create-oidc github-provider \
     --project=your-gcp-project-id --location=global \
     --workload-identity-pool=github-pool \
     --attribute-mapping="google.subject=assertion.sub,attribute.repository=assertion.repository,attribute.repository_owner=assertion.repository_owner" \
     --attribute-condition="attribute.repository='wmtechti/gcp-enterprise-platform'" \
     --issuer-uri="https://token.actions.githubusercontent.com"
   # Anotar: GCP_WORKLOAD_IDENTITY_PROVIDER=projects/<numero>/locations/global/workload-identity-pools/github-pool/providers/github-provider
   #         GCP_SERVICE_ACCOUNT=github-actions-gcp-enterprise-platform@your-gcp-project-id.iam.gserviceaccount.com
   #         (e conceder à SA do pool o papel workloadIdentityUser sobre ela, com attribute.repository condition)
   ```
   **Fallback (chave SA JSON):** `gcloud iam service-accounts keys create` para a SA acima e cadastrar o JSON completo em **Secrets → `GCP_SA_KEY`**.
5. Criar as versões iniciais dos secrets no Secret Manager **ou** deixar para o `infra-apply.yml` via GitHub Secrets (o Terraform cria os shells `external-database-url` e `jwt-secret` e só grava `secret_version` quando os valores são fornecidos):
   ```sh
   # Opção A (via GitHub Secrets no apply): TF_VAR_external_database_url, TF_VAR_jwt_secret (+ TF_VAR_db_password se enable_managed_db=true)
   # Opção B (manual, após o apply criar os shells):
   printf '<connection-string-externa>' | gcloud secrets versions add external-database-url --project=your-gcp-project-id --data-file=-
   printf '<jwt-secret-32-chars-ou-mais>' | gcloud secrets versions add jwt-secret --project=your-gcp-project-id --data-file=-
   ```
6. Cadastrar **Variables** e **Secrets** do GitHub (tabelas abaixo) e criar o **Environment `production`** no repositório (os workflows manuais/deploy rodam nele — exigir proteção/revisão conforme desejado).
7. Primeiro `infra-apply.yml` manual: `enable_managed_db=false`, `apply=false` (só plan) → revisar o artefato `tfplan` → repetir com `apply=true`.
8. Após o apply, anotar os outputs (`backend_url`, `frontend_url`, `artifact_registry_repository_id`) e, se quiser, fixar `TF_VAR_uptime_check_host` = host do `backend_url` e `VITE_API_BASE_URL` = `backend_url` nas Variables; então rodar o `deploy.yml`.

### GitHub Secrets e Variables (exata — bate com os workflows)

Settings → Secrets and variables → Actions → **Secrets** (valores reais só aqui — nunca no código):

| Nome | Tipo | Usado por | Obrigatório / quando |
|---|---|---|---|
| `GCP_SA_KEY` | Secret | fallback de auth nos 3 workflows manuais/deploy (`google-github-actions/auth` com `credentials_json`) | Só no **fallback** (chave JSON completa da SA do GitHub). Vazio se usar WIF. |
| `TF_VAR_external_database_url` | Secret | `infra-apply.yml`/`infra-destroy.yml` → env `TF_VAR_external_database_url` | Obrigatório quando `enable_managed_db=false` (vira a `secret_version` de `external-database-url`). Pode ficar vazio com `enable_managed_db=true`. |
| `TF_VAR_jwt_secret` | Secret | infra workflows → env `TF_VAR_jwt_secret` | Necessário para o backend subir autenticando (≥ 32 caracteres); sem ele o secret `jwt-secret` fica só o shell. |
| `TF_VAR_db_password` | Secret | infra workflows → env `TF_VAR_db_password` | **Somente** quando `enable_managed_db=true` (senha do Cloud SQL). |

Settings → Secrets and variables → Actions → **Variables** (não-secretas):

| Nome | Usado por | Exemplo (placeholder) / quando |
|---|---|---|
| `GCP_PROJECT_ID` | os 3 workflows manuais/deploy (`TF_VAR_gcp_project_id` / `project_id` do gcloud) | `your-gcp-project-id`. **Obrigatório** nos workflows manuais/deploy (falha cedo se vazio). |
| `GCP_REGION` | os 3 workflows manuais/deploy (input `region` do apply tem prioridade) | `southamerica-east1` (default do workflow se vazio). |
| `GCP_WORKLOAD_IDENTITY_PROVIDER` | auth preferida nos 3 workflows manuais/deploy | `projects/<numero>/locations/global/workload-identity-pools/github-pool/providers/github-provider`. Junto com `GCP_SERVICE_ACCOUNT`. |
| `GCP_SERVICE_ACCOUNT` | auth preferida nos 3 workflows manuais/deploy | `github-actions-gcp-enterprise-platform@your-gcp-project-id.iam.gserviceaccount.com`. |
| `TFSTATE_BUCKET` | infra workflows (`-backend-config bucket`) | Nome do bucket GCS de state. Vazio = `-backend=false` (state efêmero; **não** usar para apply real compartilhado). |
| `TF_VAR_uptime_check_host` | infra workflows (`TF_VAR_uptime_check_host`) | Host do backend Cloud Run (sem `https://`), ex.: `<servicedesk-backend-xxx-uc.a.run.app>`. Opcional: default `example.com` (placeholder até o primeiro apply expor `backend_url`). |
| `GCP_ARTIFACT_REGISTRY_REPOSITORY` | `deploy.yml` (prefixo das imagens) | `servicedesk` (default do workflow; = `var.artifact_registry_repository` / output `artifact_registry_repository_id`). |
| `GCP_CLOUD_RUN_BACKEND_SERVICE` | `deploy.yml` | `servicedesk-backend` (default; nome do output `backend_service_name`). |
| `GCP_CLOUD_RUN_FRONTEND_SERVICE` | `deploy.yml` | `servicedesk-frontend` (default; nome do output `frontend_service_name`). |
| `VITE_API_BASE_URL` | `deploy.yml` (build-arg do frontend) | Opcional: `https://<backend-cloud-run-url>` (output `backend_url`). Vazio = o workflow resolve a URL após o deploy do backend. |

> Os nomes acima são exatamente os referenciados nos workflows (`secrets.*`/`vars.*`) — nenhum outro secret/variable é necessário. O CI (`ci.yml`) não usa nenhum secret/variable.

## Segurança

- Nunca commitar `.env`, `*.tfvars` (nem `terraform.tfvars`) — ambos estão no `.gitignore`; só templates `*.example` com placeholders são versionados. Este é um repo **público**: nenhum segredo ou project-id real no código/histórico.
- Segredos reais vivem em GitHub Secrets e, em runtime GCP, no **Secret Manager**, lidos pelo backend via `secret_key_ref` com service account dedicada — nunca em variáveis de ambiente em texto puro (exceto valores não-secretos como issuer/audience).
- Workflows de infra/deploy são **manuais** (e o destroy exige confirmação digitada `destroy`); o CI não tem acesso a nenhuma credencial GCP. O plan do `infra-apply.yml` é salvo como artefato e o apply (quando confirmado) aplica exatamente esse plano.
- Caveats de segurança da demo (documentados no código, **não** reusar fora de dev descartável): Cloud SQL com `authorized_networks 0.0.0.0/0` quando `enable_managed_db=true` (Cloud Run sem VPC connector aqui — TODO restringir via Serverless VPC connector/private services); alert policy sem canal de notificação; SA do GitHub deve ter papéis mínimos por recurso.

## Autoria e transparência de uso de IA

Desenvolvido com assistência de IA (Claude Code/OmniRoute + orquestração Antigravity) — registro completo de agente/modelo/escopo em [`AUTORIA_IA.md`](AUTORIA_IA.md), conforme a Portaria CNPq nº 3.004/2026. Este README não duplica o registro; a fonte é o `AUTORIA_IA.md`.

## Status — Fase 3

Sub-atividades 1–4 concluídas: scaffold/governança → núcleo Service Desk + Docker validado localmente → Terraform GCP validado (`fmt`/`validate`, sem apply) → GitHub Actions + este README (YAMLs validados localmente por parse; Actions reais dependem dos secrets do Waldemar).

**Status honesto multi-cloud:** as Fases 1 (Azure), 2 (AWS) e 3 (GCP) estão **sem produção real em nenhuma cloud** — nenhum `apply`, deploy ou gasto de nuvem aconteceu até aqui. O primeiro apply/deploy real (bootstrap GCP + secrets/variables + Environment `production`) é **decisão do Waldemar** (conta, custo e momento), não código pendente.

**Próximos passos sugeridos (após decisão do Waldemar):** bootstrap GCP (projeto, APIs, WIF/SA, bucket de state) → primeiro `infra-apply.yml` → popular `external-database-url`/`jwt-secret` → primeiros pushes de imagem via `deploy.yml` → fixar `uptime_check_host`/`VITE_API_BASE_URL` a partir dos outputs → restringir o acesso público do Cloud SQL e adicionar canal de notificação ao alerta.
