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

## Images on Docker Hub

| Image | Page |
|---|---|
| `muneebshoaib16/ghosted-backend:1.0` | https://hub.docker.com/r/muneebshoaib16/ghosted-backend |
| `muneebshoaib16/ghosted-frontend:1.0` | https://hub.docker.com/r/muneebshoaib16/ghosted-frontend |

To upload a new version, sign in with `docker login`, then name the image and push it:

```powershell
docker tag ghosted-backend:1.0 muneebshoaib16/ghosted-backend:1.0
```
```powershell
docker push muneebshoaib16/ghosted-backend:1.0
```

## Run on Kubernetes (Minikube)

Create `.env` and build the images with Compose first (see above). On a laptop with 16 GB of
RAM, run only one cluster at a time.

1. Start a cluster, with one node or with two:
   ```powershell
   minikube start --driver=docker --cpus=2 --memory=2200mb
   ```
   ```powershell
   minikube start -p multinode --nodes 2 --driver=docker --cpus=2 --memory=1900mb
   ```
2. Copy the images into it. For two nodes, add `-p multinode` after `minikube`:
   ```powershell
   minikube image load ghosted-backend:1.0 ghosted-frontend:1.0
   ```
3. Deploy everything and watch the pods start:
   ```powershell
   kubectl apply -k .
   ```
   ```powershell
   kubectl get pods -o wide
   ```
4. Optional: add the sample applications:
   ```powershell
   Get-Content db\sample-data.sql | kubectl exec -i db-0 -- sh -c 'psql -q -U $POSTGRES_USER -d $POSTGRES_DB'
   ```
5. Open the app. Keep this terminal open, and add `-p multinode` for two nodes:
   ```powershell
   minikube service frontend
   ```

Switch kubectl between clusters with `kubectl config use-context minikube` or `multinode`.
Stop a cluster with `minikube stop` or `minikube stop -p multinode`. The data is kept.

### What to show

| Point | Command |
|---|---|
| Two nodes | `kubectl get nodes -o wide` |
| Pods spread across nodes | `kubectl get pods -o wide` |
| Self-healing with data kept | `kubectl delete pod db-0`, then refresh the page |
| Scaling | `kubectl scale deploy/backend --replicas=3` |
| Losing a node | `kubectl drain multinode-m02 --ignore-daemonsets`, then `kubectl uncordon multinode-m02` |

## Provision with Terraform

Terraform creates its own copy of the app on local Docker: one network, one volume and three
containers. Build the images with Compose first, then run these from the `terraform` folder:

| Step | Command |
|---|---|
| Download the providers (once) | `terraform init` |
| Show what would change | `terraform plan` |
| Create everything, then open http://localhost:8082 | `terraform apply` |
| List what Terraform manages | `terraform state list` |
| Change a setting | `terraform apply -var="ghost_after_days=10"` |
| Remove everything, **including this copy's data** | `terraform destroy` |

Terraform generates the database password and keeps it in `terraform.tfstate`, so that file
must never be committed. Git already ignores it.

## Configure a machine with Ansible

The playbook turns a plain Ubuntu machine into a Ghosted server. It installs Docker, kubectl and
Minikube, copies the app to `~/devops-project` and starts it on port 8083.

Run these inside Ubuntu (WSL), from the `ansible` folder. Set your Linux username in
`inventory.ini` first.

| Step | Command |
|---|---|
| Install Ansible (once) | `sudo apt update && sudo apt install -y ansible` |
| Check the files for mistakes | `ansible-playbook -i inventory.ini playbook.yml --syntax-check` |
| Set up the machine, then open http://localhost:8083 | `ansible-playbook -i inventory.ini playbook.yml -K` |

`-K` asks for your Ubuntu password. Run the last command twice: the second run reports
`changed=0`, because Ansible only changes what is not already correct.

WSL stops Ubuntu when no Ubuntu window is open, and the app on port 8083 stops with it.

## Port map

| Service | Container port | Port on the laptop |
|---|---|---|
| Frontend (nginx) | 80 | 8081 with Compose, 8082 with Terraform, 8083 with Ansible, 30080 as a Kubernetes NodePort |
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
| 1 | Version control | Git + GitHub | Done | `git log --oneline --graph --all` |
| 2 | Containers and orchestration | Docker, Docker Compose | Done | `docker compose ps` |
| 3 | Kubernetes, single and multi node | Minikube | Done | `kubectl get nodes,pods -o wide` |
| 4 | Automation and IaC | Terraform, Ansible | Done | `terraform apply`, `ansible-playbook -i inventory.ini playbook.yml -K` |
| 5 | CI/CD | To be decided | Planned | |
| 6 | Testing | Selenium | Planned | |
| 7 | Monitoring (bonus) | Prometheus, Grafana | Planned | |
| 8 | DevSecOps (bonus) | SonarQube, Trivy | Planned | |
