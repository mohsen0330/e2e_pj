resource "docker_network" "cicd" {
  name = var.network_name
}

# Volumes
resource "docker_volume" "jenkins_home" {
  name = "jenkins_home"
}
resource "docker_volume" "minikube" {
  name = "minikube_data"
}
resource "docker_volume" "shared_cache" {
  name = "shared_cache"
}

# Build custom images from local Dockerfiles
resource "docker_image" "jenkins_ctrl" {
  name         = "local/jenkins-casc:latest"
  build {
    context    = "${path.module}/../jenkins"
    dockerfile = "${path.module}/../jenkins/Dockerfile"
    build_args  = {
      JENKINS_ADMIN_USER = coalesce(var.jenkins_admin_user, "admin")
      JENKINS_ADMIN_PASS = coalesce(var.jenkins_admin_pass, "admin123!")
    }
  }
  keep_locally = true
}

resource "docker_image" "jenkins_agent" {
  name         = "local/jenkins-agent-tools:latest"
  build {
    context    = "${path.module}/../agent"
    dockerfile = "${path.module}/../agent/Dockerfile"
  }
  keep_locally = true
}

# Jenkins controller
resource "docker_container" "jenkins" {
  name  = "jenkins"
  image = docker_image.jenkins_ctrl.image_id
  networks_advanced {
    name = docker_network.cicd.name
  }

  ports {
    internal = 8080
    external = var.jenkins_http_port
  }
  ports {
    internal = 50000
    external = var.jenkins_agent_port
  }

  mounts {
    target = "/var/jenkins_home"
    source = docker_volume.jenkins_home.name
    type   = "volume"
  }

  env = [
    "JAVA_OPTS=-Djenkins.install.runSetupWizard=false",
    "JENKINS_ADMIN_USER=${var.jenkins_admin_user}",
    "JENKINS_ADMIN_PASS=${var.jenkins_admin_pass}",
    "DOCKERHUB_USERNAME=${var.dockerhub_username}",
    "DOCKERHUB_TOKEN=${var.dockerhub_token}",
  ]

  # Make sure volumes exist first
  depends_on = [docker_volume.jenkins_home, docker_network.cicd]
}

# Static Jenkins agent (jnlp)
resource "docker_container" "agent" {
  name  = "jenkins-agent"
  image = docker_image.jenkins_agent.image_id

  networks_advanced {
    name = docker_network.cicd.name
  }

  # Allow Docker builds inside the agent
  mounts {
    target = "/var/run/docker.sock"
    source = "/var/run/docker.sock"
    type   = "bind"
  }
  mounts {
    target = "/cache"
    source = docker_volume.shared_cache.name
    type   = "volume"
  }

  env = [
    "JENKINS_URL=http://${docker_container.jenkins.name}:8080",
  ]

  depends_on = [docker_container.jenkins]
}

# Privileged "tools" container to run Minikube and install Argo CD
resource "docker_container" "tools" {
  name  = "tools"
  image = var.tools_image
  privileged = true

  networks_advanced {
    name = docker_network.cicd.name
  }

  mounts {
    target = "/var/run/docker.sock"
    source = "/var/run/docker.sock"
    type   = "bind"
  }
  mounts {
    target = "/minikube"
    source = docker_volume.minikube.name
    type   = "volume"
  }

  entrypoint = ["/bin/sh","-c"]
  command = ["sleep infinity"]

  depends_on = [docker_network.cicd, docker_volume.minikube]
}

# Kick off Minikube and Argo CD install inside the tools container
resource "null_resource" "minikube_and_argocd" {
  depends_on = [docker_container.tools]

  provisioner "local-exec" {
    command = <<EOT
docker cp ${path.module}/scripts/start_minikube.sh tools:/start_minikube.sh
docker cp ${path.module}/scripts/install_argocd.sh tools:/install_argocd.sh
docker exec tools sh -c "chmod +x /start_minikube.sh /install_argocd.sh && /start_minikube.sh ${var.minikube_k8s_version} && /install_argocd.sh ${var.argocd_version}"
EOT
  }
}


# NGINX reverse proxy
resource "docker_container" "nginx_proxy" {
  name  = "jenkins-proxy"
  image = "nginx:alpine"
  networks_advanced {
    name = docker_network.cicd.name
    # optional: set an alias in the docker network
    aliases = ["jenkins-main"]
  }

  # Bind our nginx.conf into the container
  mounts {
    target = "/etc/nginx/nginx.conf"
    source = "${path.cwd}/../reverse-proxy/nginx.conf"
    type   = "bind"
    #read_only = true
  }

  # Expose to host on port 80
  ports {
    internal = 80
    external = 80
  }

  depends_on = [
    docker_container.jenkins
  ]
}
