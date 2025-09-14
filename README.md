# Python → Jenkins → Docker Hub → Argo CD on Minikube (Terraform/Docker)

Spin up a **local, disposable CI/CD lab** with one command sequence:

- **Terraform (Docker provider)** creates:
  - `jenkins` controller (LTS) with JCasC, plugins, and sane defaults
  - `jenkins-agent` (Python, Docker CLI, kubectl, helm, argocd, trivy, bandit, pip-audit)
  - `tools` (privileged) that **runs Minikube** (Docker driver) and installs **Argo CD**
- **Jenkinsfile**: test → lint → security scan → build/push image → bump GitOps image tag → Argo CD sync to **Minikube**
- **GitOps**: Kubernetes manifests watched by Argo CD (you supply a Git remote)

> ⚠️ This is a self-contained local lab for learning. For real prod, use managed K8s, hardened Jenkins, remote artifact stores, signed images, OIDC, and a secret manager.

---

## Prereqs

- Docker Desktop or Docker Engine (Linux). Ensure you can run privileged containers.
- Terraform ≥ 1.6
- A Git repo (local or remote). For Argo CD to pick up changes, push commits to a reachable remote (e.g., GitHub).
- Docker Hub account + a PAT (token) with `write:packages` scope.

Optional (host): `kubectl`, `argocd` CLI for inspection. The Jenkins agent includes them anyway.

---

## Quick start

```bash
# 1) Configure secrets as env vars (Terraform will pass where needed)
export DOCKERHUB_USERNAME="your-dockerhub-username"
export DOCKERHUB_TOKEN="your-dockerhub-token"
# Optional: initial Jenkins admin creds (defaults shown below)
export JENKINS_ADMIN_USER="admin"
export JENKINS_ADMIN_PASS="admin123!"

# 2) Terraform up
cd terraform
terraform init
terraform apply -auto-approve

# 3) Get Jenkins URL and password
# Jenkins is published on localhost:8080
# If you changed admin creds via env, use those; otherwise see the initial password in container logs:
docker logs jenkins 2>&1 | grep "Created user:" -n -A2

# 4) In Jenkins UI:
# - Create a Multibranch Pipeline or Pipeline job pointing to this repo.
# - Provide DOCKERHUB_USERNAME/DOCKERHUB_TOKEN as Jenkins credentials (the JCasC also accepts env-injected secrets).

# 5) Push this repo to a remote and set ARGOCD_APP repoURL (gitops/argocd-application.yaml).
#    Commit and push. Argo CD in Minikube will track it.
```

### Destroy
```bash
cd terraform
terraform destroy -auto-approve
# (Removes containers, Minikube data volume, network, etc.)
```

---

## What gets created

- Docker network: `cicd-net`
- Volumes for Jenkins home, Minikube, and shared cache
- Containers:
  - `jenkins` (controller) → http://localhost:8080
  - `jenkins-agent` (jnlp static agent) w/ Docker socket, kubectl, helm, argocd, trivy
  - `tools` (privileged) → starts **Minikube** (Docker driver) and installs **Argo CD**

Argo CD server is exposed via a NodePort on Minikube. You can port-forward from host if needed:
```bash
kubectl -n argocd port-forward svc/argocd-server 8443:443
# https://localhost:8443  (admin / printed-in-readme)
```

---

## CI/CD Stages (Jenkinsfile)

1. Setup Python env and cache deps
2. Lint: `flake8`, `black --check`
3. Test: `pytest --junitxml`
4. SAST/SCA: `bandit`, `pip-audit`
5. Build image → tag `${DOCKERHUB_USERNAME}/python-sample:${GIT_SHORT_SHA}`
6. Image scan: `trivy image --exit-code 1` on high/crit
7. Push to Docker Hub
8. Bump `gitops/k8s/deployment.yaml` image tag and commit/push
9. Trigger Argo CD sync (or rely on auto-sync)

---

## Configure Argo CD repo

Edit `gitops/argocd-application.yaml`:
- Set `spec.source.repoURL` to your repo remote (HTTPS is fine).
- Optionally set a specific branch under `targetRevision` (defaults to `main`).

Apply changes by committing/pushing; Argo CD will reconcile automatically.

---

## Notes & Best Practices baked in

- **JCasC** for deterministic Jenkins setup
- Separate **controller** and **agent** images
- **Trivy + Bandit + pip-audit** in pipeline
- **Immutable image tags** (git SHA)
- **GitOps** flow (no `kubectl apply` from Jenkins)
- Terraform state is local by default; switch to a remote backend for teams
- Secrets via env/credentials (use Vault/SOPS in real deployments)
# e2e_pj
