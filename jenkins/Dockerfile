FROM jenkins/jenkins:lts

ARG JENKINS_ADMIN_USER=admin
ARG JENKINS_ADMIN_PASS=admin123!

USER root
RUN apt-get update && apt-get install -y curl git jq && rm -rf /var/lib/apt/lists/*

# Install plugins via plugin-installation-manager
COPY plugins.txt /usr/share/jenkins/ref/plugins.txt
RUN jenkins-plugin-cli --plugin-file /usr/share/jenkins/ref/plugins.txt

# Configuration as Code
RUN mkdir -p /var/jenkins_home/casc
COPY casc.yaml /var/jenkins_home/casc/casc.yaml

# Seed job (optional): create "cicd-pipeline" if desired (left as comment - user can enable)
# COPY init.groovy.d/seed.groovy /usr/share/jenkins/ref/init.groovy.d/seed.groovy

# Create admin via groovy
RUN mkdir -p /usr/share/jenkins/ref/init.groovy.d
COPY init.groovy.d/basic-security.groovy /usr/share/jenkins/ref/init.groovy.d/basic-security.groovy
ENV JENKINS_ADMIN_USER=${JENKINS_ADMIN_USER}
ENV JENKINS_ADMIN_PASS=${JENKINS_ADMIN_PASS}

ENV CASC_JENKINS_CONFIG=/var/jenkins_home/casc/casc.yaml
USER jenkins
