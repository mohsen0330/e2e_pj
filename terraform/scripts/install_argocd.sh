#!/bin/sh
set -euo pipefail

ARGO_VER="${1:-v2.12.3}"

# Install Argo CD (manifests)
kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -
kubectl -n argocd apply -f https://raw.githubusercontent.com/argoproj/argo-cd/${ARGO_VER}/manifests/install.yaml

# Patch server service to NodePort for easy access (demo purposes)
kubectl -n argocd patch svc argocd-server -p '{"spec": {"type": "NodePort"}}' || true

# Print initial admin password
echo "Argo CD admin password (secret 'argocd-initial-admin-secret'): "
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d; echo
