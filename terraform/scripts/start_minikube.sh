#!/bin/sh
set -euo pipefail

K8S_VERSION="${1:-v1.30.0}"

# Install needed tools in the tools container
apk update >/dev/null 2>&1 || true
apk add --no-cache curl bash jq tar unzip git >/dev/null 2>&1 || true

# Install kubectl
if ! command -v kubectl >/dev/null 2>&1; then
  curl -L -o /usr/local/bin/kubectl https://storage.googleapis.com/kubernetes-release/release/${K8S_VERSION#/v}/bin/linux/amd64/kubectl || \
  curl -L -o /usr/local/bin/kubectl https://dl.k8s.io/release/${K8S_VERSION}/bin/linux/amd64/kubectl
  chmod +x /usr/local/bin/kubectl
fi

# Install minikube
if ! command -v minikube >/dev/null 2>&1; then
  curl -Lo minikube https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64
  install minikube /usr/local/bin/minikube
fi

# Start minikube using Docker driver
if ! minikube status >/dev/null 2>&1; then
  minikube start --driver=docker --kubernetes-version=${K8S_VERSION} --cpus=2 --memory=4096 --container-runtime=docker
fi

# Enable ingress & metrics-server (useful for demos)
minikube addons enable ingress || true
minikube addons enable metrics-server || true

echo "✅ Minikube is up"
kubectl get nodes -o wide
