# Start from an Ubuntu base with many preinstalled tools
FROM ubuntu:22.04

ENV DEBIAN_FRONTEND=noninteractive

# Basics + Python + Docker CLI + kubectl + helm + argocd + trivy + dev tools
RUN apt-get update && apt-get install -y     curl ca-certificates gnupg lsb-release apt-transport-https software-properties-common     git jq make bash sudo     python3 python3-venv python3-pip     openjdk-17-jre-headless     && rm -rf /var/lib/apt/lists/*

# Docker CLI
RUN mkdir -p /etc/apt/keyrings &&     curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /etc/apt/keyrings/docker.gpg &&     echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" > /etc/apt/sources.list.d/docker.list &&     apt-get update && apt-get install -y docker-ce-cli && rm -rf /var/lib/apt/lists/*

# kubectl
RUN curl -L -o /usr/local/bin/kubectl https://storage.googleapis.com/kubernetes-release/release/v1.30.0/bin/linux/amd64/kubectl ||     curl -L -o /usr/local/bin/kubectl https://dl.k8s.io/release/v1.30.0/bin/linux/amd64/kubectl &&     chmod +x /usr/local/bin/kubectl

# helm
RUN curl -L https://get.helm.sh/helm-v3.15.3-linux-amd64.tar.gz -o /tmp/helm.tgz &&     tar -xzf /tmp/helm.tgz -C /tmp && mv /tmp/linux-amd64/helm /usr/local/bin/helm && chmod +x /usr/local/bin/helm

# argocd
RUN curl -sSL -o /usr/local/bin/argocd https://github.com/argoproj/argo-cd/releases/download/v2.12.3/argocd-linux-amd64 && chmod +x /usr/local/bin/argocd

# trivy
RUN curl -fsSL https://aquasecurity.github.io/trivy-repo/deb/public.key | gpg --dearmor -o /usr/share/keyrings/trivy.gpg &&     echo "deb [signed-by=/usr/share/keyrings/trivy.gpg] https://aquasecurity.github.io/trivy-repo/deb $(lsb_release -cs) main" > /etc/apt/sources.list.d/trivy.list &&     apt-get update && apt-get install -y trivy && rm -rf /var/lib/apt/lists/*

# Python security tools
RUN pip3 install --no-cache-dir --upgrade pip     && pip3 install --no-cache-dir flake8 black pytest pytest-cov bandit pip-audit

# Jenkins JNLP
RUN useradd -m -s /bin/bash jenkins && echo "jenkins ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/jenkins
USER jenkins
WORKDIR /home/jenkins
CMD ["/bin/bash", "-lc", "sleep infinity"]
