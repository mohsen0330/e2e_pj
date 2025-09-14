pipeline {
  agent { label '' } // any connected agent (our static 'jenkins-agent')

  environment {
    APP_NAME = 'python-sample'
    REGISTRY = "${env.DOCKERHUB_USERNAME}"
    IMAGE    = "${env.DOCKERHUB_USERNAME}/python-sample"
  }

  options {
    timestamps()
    ansiColor('xterm')
    buildDiscarder(logRotator(daysToKeepStr: '14', numToKeepStr: '30'))
    durabilityHint('MAX_SURVIVABILITY')
  }

  stages {
    stage('Checkout') {
      steps {
        checkout scm
        sh 'git rev-parse --short HEAD > .gitsha'
      }
    }

    stage('Python Setup') {
      steps {
        sh '''
          python3 -m venv .venv
          . .venv/bin/activate
          pip install -r app/requirements.txt
        '''
      }
    }

    stage('Lint & Test') {
      steps {
        sh '''
          . .venv/bin/activate
          pip install -U pip flake8 black pytest pytest-cov
          flake8 app || true
          black --check app
          pytest -q --disable-warnings --maxfail=1 --junitxml=report.xml
        '''
      }
      post {
        always {
          junit 'report.xml'
        }
      }
    }

    stage('Security Scans') {
      steps {
        sh '''
          . .venv/bin/activate
          pip install bandit pip-audit
          bandit -q -r app || true
          pip-audit -r app/requirements.txt || true
        '''
      }
    }

    stage('Build Image') {
      steps {
        sh '''
          GIT_SHA=$(cat .gitsha)
          docker build -t ${IMAGE}:${GIT_SHA} -f app/Dockerfile app
          docker tag ${IMAGE}:${GIT_SHA} ${IMAGE}:latest
        '''
      }
    }

    stage('Trivy Scan') {
      steps {
        sh '''
          GIT_SHA=$(cat .gitsha)
          trivy image --severity HIGH,CRITICAL --exit-code 1 --no-progress ${IMAGE}:${GIT_SHA} || (echo "Vulns found"; exit 1)
        '''
      }
    }

    stage('Push Image') {
      steps {
        withCredentials([usernamePassword(credentialsId: 'dockerhub-creds', usernameVariable: 'DH_USER', passwordVariable: 'DH_PASS')]) {
          sh '''
            echo "$DH_PASS" | docker login -u "$DH_USER" --password-stdin
            GIT_SHA=$(cat .gitsha)
            docker push ${IMAGE}:${GIT_SHA}
            docker push ${IMAGE}:latest
          '''
        }
      }
    }

    stage('Bump GitOps Image Tag') {
      steps {
        sh '''
          GIT_SHA=$(cat .gitsha)
          sed -i "s|DOCKERHUB_USERNAME/python-sample:CHANGE_ME_TAG|${IMAGE}:${GIT_SHA}|g" gitops/k8s/deployment.yaml
          git config user.email "ci@example.local"
          git config user.name "jenkins-ci"
          git add gitops/k8s/deployment.yaml
          git commit -m "chore(gitops): bump image tag to ${IMAGE}:${GIT_SHA} [ci skip]" || true
          git push origin HEAD:${env.BRANCH_NAME} || true
        '''
      }
    }

    stage('Argo CD Sync (optional)') {
      when { expression { return false } } // ArgoCD auto-sync is enabled; flip to true to force manual sync via CLI
      steps {
        sh '''
          # Example: argocd login + argocd app sync (requires port-forward and creds)
          echo "Skipping manual sync; Argo CD auto-sync should apply."
        '''
      }
    }
  }

  post {
    always {
      cleanWs(deleteDirs: true)
    }
  }
}
