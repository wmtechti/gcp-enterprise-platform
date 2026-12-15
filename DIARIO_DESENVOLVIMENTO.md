# DIARIO_DESENVOLVIMENTO.md

## 2026-12-15 — Sub-atividade 1: Scaffold & Governança (Fase 3 GCP)

**Contexto:** Inicialização do repositório público `wmtechti/gcp-enterprise-platform` para a Fase 3 GCP do portfólio Multi-Cloud de Waldemar Maldonado (wmtechti), branch `main` — terceiro repo multi-cloud após Azure (Fase 1) e AWS (Fase 2).

**O que foi feito:** Criação dos arquivos de scaffold e governança da Sub-atividade 1 — `.gitignore` (GCP/Terraform/.NET/Node, sem ignorar `.env.example`), `.env.example` só com placeholders, `AUTORIA_IA.md`, `PENDENCIAS.md` (checklist Subs 1-4) e este diário.

**Decisões:** Repositório público desde o início, sem segredos commitados (só placeholders/GitHub Secrets); custo mínimo por padrão via banco externo (`ENABLE_MANAGED_DB=false` + `EXTERNAL_DATABASE_URL`).

**Pendências:** Sub-atividade 2 — Núcleo App+Docker; Sub-atividade 3 — Terraform GCP; Sub-atividade 4 — GitHub Actions+README. Bootstrap GCP/credenciais reais e primeiro apply dependem de decisão do Waldemar.

## 2026-12-15 — Sub-atividade 2: Núcleo App + Docker (Fase 3 GCP)

**Contexto:** Reuso do núcleo validado da Fase 1 Azure para a Fase 3 GCP, mantendo funcionalidade idêntica sem inventar integração GCP no código da app (Terraform é a Sub-3).

**O que foi feito:** Cópia seletiva de `backend/` (.NET 8, `ServiceDesk.sln`), `frontend/` (React/Vite com lockfile) e `docker-compose.yml` da Azure para este repo, excluindo bin/obj/node_modules/dist/.env/.git; `.dockerignore` raiz e por contexto trazidos da fonte. Validação local completa: `dotnet test` 15/15, `npm ci`+`npm run build` OK, `docker compose up --build -d` com `/health` 200 "Healthy" na porta 5000 (frontend 5173 também 200), seguido de `docker compose down`.

**Decisões:** Fonte já neutra quanto a Azure/AWS (grep sem ocorrências em backend/frontend/compose/Dockerfiles), portanto nenhuma adaptação de nome/variável foi necessária; placeholders locais de compose/appsettings mantidos como defaults de desenvolvimento, sem segredo real. Artefatos gerados nos testes removidos e confirmados gitignored/fora do commit.

**Pendências:** Sub-atividade 3 — Terraform GCP; Sub-atividade 4 — GitHub Actions+README. Bootstrap GCP/credenciais reais e primeiro apply dependem de decisão do Waldemar.

## 2026-12-15 — Sub-atividade 3: Terraform GCP (Fase 3 GCP)

**Contexto:** Infraestrutura GCP da Fase 3 em `infra/terraform/`, seguindo a estrutura das Fases 1-2 (Azure/AWS) com recursos GCP verdadeiros (provider `hashicorp/google ~> 6.0`, validado 6.50.0 via `init -backend=false`).

**O que foi feito:** Módulo Terraform com Artifact Registry (Docker), dois serviços Cloud Run v2 scale-to-zero (backend porta 8080, frontend porta 80 — conferidos nos Dockerfiles/nginx.conf), bucket GCS de anexos, Secret Manager (`external-database-url` + `jwt-secret`, só shells/`secret_version` condicional), service account dedicada do backend com acesso mínimo aos secrets, uptime check + alert policy mínimos e Cloud SQL PostgreSQL 16 condicional. Validação via Docker `hashicorp/terraform:1.9`: `terraform fmt`, `fmt -check` e `validate` OK (exit 0); `.terraform/` removido, `.terraform.lock.hcl` versionado como nas Fases 1-2.

**Decisões:** `enable_managed_db=false` por padrão (custo mínimo): Cloud Run usa `external_database_url` do Secret Manager, sem Cloud SQL; valores reais só via `TF_VAR_*`/fora do repo; backend roda com service account dedicada mínima; região default `southamerica-east1` (coerente com `.env.example`); `project_id` placeholder `your-gcp-project-id`.

**Pendências:** Sub-atividade 4 — GitHub Actions+README. Nenhum `plan`/`apply` real foi executado (sem credenciais/autorização); bootstrap GCP (projeto, bucket de state, secrets reais) depende de decisão do Waldemar.

## 2026-12-15 — Sub-atividade 4: GitHub Actions + README (Fase 3 GCP)

**Contexto:** Fechamento da Fase 3 GCP em `wmtechti/gcp-enterprise-platform`, adaptando o padrão validado das Fases 1 (Azure) e 2 (AWS) aos nomes reais deste repo (variáveis/outputs de `infra/terraform/`, `.env.example`, um único repositório Artifact Registry) — sem tocar no Terraform validado na Sub-3.

**O que foi feito:** Criados os quatro workflows (`.github/workflows/ci.yml` com jobs backend/frontend/docker/terraform sem credencial GCP; `infra-apply.yml` e `infra-destroy.yml` manuais com auth Workload Identity Federation preferida e fallback de chave SA, estado GCS via `TFSTATE_BUCKET`; `deploy.yml` manual/tag `v*` com build+push ao Artifact Registry e `gcloud run deploy` nos dois Cloud Run services) e o `README.md` completo da Fase 3 (escopo/contexto no padrão do portfólio, diagrama Mermaid, comparativo Azure×AWS×GCP, instruções locais/Terraform, bootstrap GCP e tabelas exatas de Secrets/Variables). YAMLs validados localmente por `yaml.safe_load` (após corrigir um `:` não-quoted em nome de step); nenhum apply/deploy GCP real executado.

**Decisões:** WIF preferida com fallback `GCP_SA_KEY` documentado (padrão AWS OIDC/chaves das Fases 1-2 adaptado ao GCP); backend e frontend como imagens distintas no **mesmo** repo Artifact Registry `servicedesk` (sem repo novo e sem alterar o Terraform); deploy builda o frontend depois do backend para embutir a URL real do Cloud Run em `VITE_API_BASE_URL`; `infra-apply` só aplica o plano salvo quando o input `apply=true`.

**Pendências:** Nenhuma pendência aberta da Fase 3 no código. Bootstrap GCP (projeto, APIs, WIF/SA, bucket de state, Secrets/Variables) e o primeiro apply/deploy real são decisão do Waldemar — pendência externa/decisão, não código pendente.

## 2026-12-15 — Encerramento da Fase 3 GCP: CI verde no GitHub

**Contexto:** Revisão final do orquestrador após a Sub-atividade 4, antes de declarar a Fase 3 concluída.

**O que foi feito:** `gh run list`/`gh run view` do `ci.yml` (run 49592070762) acompanhado até a conclusão — jobs Backend (.NET 8, 35s), Frontend (10s), Terraform fmt+validate (10s) e Docker images build-only (41s) todos verdes, run `completed/success` em 2m11s.

**Decisões:** Registrado como entrada separada (append-only) porque o CI verde é evidência posterior à Sub-4, não parte dela; nenhuma correção de código foi necessária.

**Pendências:** Nenhuma no código. Bootstrap GCP e primeiro apply real = decisão do Waldemar (ver `infra-docs/DECISOES-PENDENTES.md`).
