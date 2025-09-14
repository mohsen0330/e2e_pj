variable "network_name" { default = "cicd-net" }
variable "jenkins_image" { default = "jenkins/jenkins:lts" }
variable "agent_image"   { default = "ghcr.io/catthehacker/ubuntu:act-latest" } # base; we'll layer tools
variable "tools_image"   { default = "docker:27-dind" }

variable "jenkins_http_port" { default = 8080 }
variable "jenkins_agent_port" { default = 50000 }

variable "jenkins_admin_user" {
  type        = string
  sensitive   = true
  description = "Jenkins admin user"
}

variable "jenkins_admin_pass" {
  type        = string
  sensitive   = true
  description = "Jenkins admin password"
}

variable "dockerhub_username" {
  type        = string
  sensitive   = true
  description = "Docker Hub username"
}

variable "dockerhub_token" {
  type        = string
  sensitive   = true
  description = "Docker Hub token"
}

variable "minikube_k8s_version" {
  default = "v1.30.0"
}

variable "argocd_version" {
  default = "v2.12.3"
}
