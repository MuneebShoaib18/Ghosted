# Ghosted

A small web app for tracking job and internship applications. If a company stays silent for
21 days, the application is marked as **ghosted**, and the app shows your real reply rate.
It is the sample application for a DevOps semester project.

## Architecture

```
Browser --> Frontend (nginx, HTML/JS) --> Backend API (Flask) --> Database (PostgreSQL)
```

Each tier runs in its own container, so each one can be built, replaced and scaled separately.

## How to run

You need Docker Desktop. Run these in PowerShell from the project folder.

1. Create your settings file, then open `.env` and change the password:
   ```powershell
   Copy-Item .env.example .env
   ```
2. Build and start the three containers:
   ```powershell
   docker compose up -d --build
   ```
3. Optional: add six sample applications:
   ```powershell
   docker compose exec db sh -c 'psql -U $POSTGRES_USER -d $POSTGRES_DB -f /sample-data.sql'
   ```
4. Open http://localhost:8081

To stop it, run `docker compose down`. The data is kept in a volume.
Adding `-v` to that command deletes the data as well.

## Port map

| Service | Container port | Port on the laptop |
|---|---|---|
| Frontend (nginx) | 80 | 8081 with Compose, 30080 as a Kubernetes NodePort |
| Backend (Flask) | 5000 | not exposed, reached through nginx |
| PostgreSQL | 5432 | not exposed, internal only |

## Folder structure

| Folder | Contents |
|---|---|
| `frontend/` | Web page and its Dockerfile |
| `backend/` | REST API and its Dockerfile |
| `db/` | Database table and optional sample data |
| `k8s/` | Kubernetes manifests |
| `terraform/` | Infrastructure as code |
| `ansible/` | Machine configuration playbooks |
| `screenshots/` | Evidence for each requirement |

## Branching

| Branch | Purpose |
|---|---|
| `main` | Stable versions only |
| `dev` | Finished features are combined here |
| `feature/*` | One branch per piece of work, merged into `dev` |

## Requirements checklist

| # | Requirement | Tool | Status | Command to demonstrate |
|---|---|---|---|---|
| 1 | Version control | Git + GitHub | In progress | `git log --oneline --graph --all` |
| 2 | Containers and orchestration | Docker, Docker Compose | Runs locally, images not on Docker Hub yet | `docker compose ps` |
| 3 | Kubernetes, single and multi node | Minikube | Planned | |
| 4 | Automation and IaC | Terraform, Ansible | Planned | |
| 5 | CI/CD | To be decided | Planned | |
| 6 | Testing | Selenium | Planned | |
| 7 | Monitoring (bonus) | Prometheus, Grafana | Planned | |
| 8 | DevSecOps (bonus) | SonarQube, Trivy | Planned | |
