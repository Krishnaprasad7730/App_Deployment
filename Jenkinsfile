pipeline {
    agent any

    options {
        skipDefaultCheckout(true)
        disableConcurrentBuilds()
    }

    parameters {
        string(name: 'AWS_REGION', defaultValue: 'ap-south-2', description: 'AWS region')
        string(name: 'AWS_ACCOUNT_ID', defaultValue: '597631670041', description: 'AWS account ID')
        string(name: 'ECR_REPOSITORY', defaultValue: 'employee-portal-poc', description: 'ECR repository')
    }

    environment {
        SKIP_CI       = 'false'
        RUN_TERRAFORM = 'false'
        RUN_APP       = 'false'
        ECR_AVAILABLE = 'false'
    }

    stages {

        stage('Checkout') {
            steps {
                checkout scm

                script {
                    def commitMessage = sh(
                        script: 'git log -1 --pretty=%s',
                        returnStdout: true
                    ).trim()

                    if (commitMessage.startsWith('Update Employee Portal image to ')) {
                        env.SKIP_CI = 'true'
                        echo 'GitOps image update detected. Skipping recursive CI.'
                    } else {
                        def changedFiles = []

                        currentBuild.changeSets.each { changeSet ->
                            changeSet.items.each { change ->
                                change.affectedFiles.each { file ->
                                    changedFiles.add(file.path)
                                }
                            }
                        }

                        if (changedFiles.isEmpty()) {
                            echo 'No changelog available. Running full validation.'
                            env.RUN_TERRAFORM = 'true'
                            env.RUN_APP = 'true'
                        } else {
                            echo "Changed files: ${changedFiles}"

                            env.RUN_TERRAFORM = changedFiles.any {
                                it.startsWith('terraform/')
                            } ? 'true' : 'false'

                            env.RUN_APP = changedFiles.any {
                                it == 'Dockerfile' ||
                                it.startsWith('app/') ||
                                it.startsWith('nginx/') ||
                                it.startsWith('tests/') ||
                                it.startsWith('charts/employee-portal/') ||
                                it.startsWith('requirements-') ||
                                it == 'requirements.txt' ||
                                it == 'pyproject.toml' ||
                                it == 'poetry.lock' ||
                                it == 'package.json' ||
                                it == 'package-lock.json' ||
                                it == 'sonar-project.properties' ||
                                it == 'Jenkinsfile'
                            } ? 'true' : 'false'
                        }
                    }

                    echo "SKIP_CI: ${env.SKIP_CI}"
                    echo "RUN_TERRAFORM: ${env.RUN_TERRAFORM}"
                    echo "RUN_APP: ${env.RUN_APP}"
                }
            }
        }

        stage('Terraform Validation') {
            when {
                expression {
                    env.SKIP_CI != 'true' &&
                    env.RUN_TERRAFORM == 'true'
                }
            }

            steps {
                sh '''
                    set -e

                    terraform fmt -check -recursive terraform

                    for dir in \
                        terraform/bootstrap-state \
                        terraform/environments/dev \
                        terraform/environments/dev/addons
                    do
                        echo "Validating $dir"

                        cd "$WORKSPACE/$dir"

                        terraform init \
                            -backend=false \
                            -input=false \
                            -no-color

                        terraform validate -no-color
                    done

                    echo "Terraform validation successful."
                '''
            }
        }

        stage('Validate Application Files') {
            when {
                expression {
                    env.SKIP_CI != 'true' &&
                    env.RUN_APP == 'true'
                }
            }

            steps {
                sh '''
                    set -e

                    test -f Dockerfile
                    test -f app/index.html
                    test -f nginx/default.conf
                    test -f charts/employee-portal/Chart.yaml
                    test -f charts/employee-portal/values.yaml
                    test -f sonar-project.properties
                    test -d tests

                    echo "Application files validated."
                '''
            }
        }

        stage('Run Tests') {
            when {
                expression {
                    env.SKIP_CI != 'true' &&
                    env.RUN_APP == 'true'
                }
            }

            steps {
                sh '''
                    set -e

                    python3 -m venv .venv

                    .venv/bin/pip install --upgrade pip
                    .venv/bin/pip install pytest

                    .venv/bin/pytest tests/ -v
                '''
            }
        }

        stage('Gitleaks Secret Scan') {
            when {
                expression {
                    env.SKIP_CI != 'true' &&
                    env.RUN_APP == 'true'
                }
            }

            steps {
                sh '''
                    set -e

                    gitleaks git . \
                        --redact \
                        --exit-code 1

                    echo "Gitleaks scan passed."
                '''
            }
        }

        stage('SonarQube Analysis and Quality Gate') {
            when {
                expression {
                    env.SKIP_CI != 'true' &&
                    env.RUN_APP == 'true'
                }
            }

            steps {
                script {
                    def scannerHome = tool 'SonarScanner'

                    withSonarQubeEnv('SonarQubeCloud') {
                        sh """
                            set -e

                            "${scannerHome}/bin/sonar-scanner" \
                                -Dsonar.qualitygate.wait=true \
                                -Dsonar.qualitygate.timeout=300
                        """
                    }
                }
            }
        }

        stage('Build Docker Image') {
            when {
                expression {
                    env.SKIP_CI != 'true' &&
                    env.RUN_APP == 'true'
                }
            }

            steps {
                script {
                    def shortSha = sh(
                        script: 'git rev-parse --short=7 HEAD',
                        returnStdout: true
                    ).trim()

                    // Unique tag for immutable ECR repositories.
                    env.IMAGE_TAG = "${shortSha}-${env.BUILD_NUMBER}"

                    sh '''
                        set -e

                        docker build \
                            --pull \
                            -t employee-portal:$IMAGE_TAG \
                            .
                    '''

                    echo "Built image: employee-portal:${env.IMAGE_TAG}"
                }
            }
        }

        stage('Trivy Image Security Scan') {
            when {
                expression {
                    env.SKIP_CI != 'true' &&
                    env.RUN_APP == 'true'
                }
            }

            steps {
                sh '''
                    set -e

                    mkdir -p "$HOME/.cache/trivy"

                    trivy \
                        --config /dev/null \
                        --cache-dir "$HOME/.cache/trivy" \
                        image \
                        --exit-code 1 \
                        --severity HIGH,CRITICAL \
                        --ignore-unfixed \
                        employee-portal:$IMAGE_TAG

                    echo "Trivy scan passed."
                '''
            }
        }

        stage('Push to Amazon ECR') {
            when {
                expression {
                    env.SKIP_CI != 'true' &&
                    env.RUN_APP == 'true'
                }
            }

            steps {
                script {
                    env.ECR_URI = sh(
                        script: """
                            aws ecr describe-repositories \
                                --repository-names '${params.ECR_REPOSITORY}' \
                                --region '${params.AWS_REGION}' \
                                --query 'repositories[0].repositoryUri' \
                                --output text
                        """,
                        returnStdout: true
                    ).trim()

                    if (!env.ECR_URI.startsWith(
                        "${params.AWS_ACCOUNT_ID}.dkr.ecr."
                    )) {
                        error('ECR account ID validation failed.')
                    }

                    sh '''
                        set -e

                        aws ecr get-login-password \
                            --region "$AWS_REGION" |
                            docker login \
                                --username AWS \
                                --password-stdin "$ECR_URI"

                        docker tag \
                            employee-portal:$IMAGE_TAG \
                            "$ECR_URI:$IMAGE_TAG"

                        docker push "$ECR_URI:$IMAGE_TAG"

                        echo "Image successfully pushed to ECR."
                    '''

                    env.ECR_AVAILABLE = 'true'
                }
            }
        }

        stage('Update GitOps Image Tag') {
            when {
                expression {
                    env.SKIP_CI != 'true' &&
                    env.RUN_APP == 'true' &&
                    env.ECR_AVAILABLE == 'true'
                }
            }

            steps {
                withCredentials([
                    string(
                        credentialsId: 'github-token',
                        variable: 'GITHUB_TOKEN'
                    )
                ]) {
                    sh '''
                        set -e

                        VALUES_FILE="charts/employee-portal/values.yaml"

                        python3 - <<'PY'
import os
import re
import sys
from pathlib import Path

values_file = Path("charts/employee-portal/values.yaml")

if not values_file.exists():
    sys.exit("Helm values.yaml not found")

content = values_file.read_text()

repository = os.environ["ECR_URI"]
image_tag = os.environ["IMAGE_TAG"]

content, repo_count = re.subn(
    r"(?m)^(\\s*repository:\\s*).*$",
    lambda m: m.group(1) + repository,
    content,
    count=1
)

content, tag_count = re.subn(
    r"(?m)^(\\s*tag:\\s*).*$",
    lambda m: m.group(1) + '"' + image_tag + '"',
    content,
    count=1
)

if repo_count != 1 or tag_count != 1:
    sys.exit("Unable to update image repository/tag in Helm values.yaml")

values_file.write_text(content)

print("Helm values updated successfully.")
PY

                        git config user.name "Krishnaprasad7730"
                        git config user.email "karanamkrishna7730@gmail.com"

                        git add "$VALUES_FILE"

                        if git diff --cached --quiet; then
                            echo "No changes to commit."
                            exit 0
                        fi

                        git commit -m "Update Employee Portal image to ${IMAGE_TAG}"

                        ASKPASS_SCRIPT="$WORKSPACE/.git-askpass.sh"

                        cat > "$ASKPASS_SCRIPT" <<'EOF'
#!/bin/sh
case "$1" in
    *Username*) printf '%s\\n' "Krishnaprasad7730" ;;
    *Password*) printf '%s\\n' "$GITHUB_TOKEN" ;;
esac
EOF

                        chmod 700 "$ASKPASS_SCRIPT"

                        trap 'rm -f "$ASKPASS_SCRIPT"' EXIT

                        GIT_ASKPASS="$ASKPASS_SCRIPT" \
                        GIT_TERMINAL_PROMPT=0 \
                        git push \
                            https://github.com/Krishnaprasad7730/App_Deployment.git \
                            HEAD:main

                        echo "GitOps update pushed to App_Deployment."
                    '''
                }
            }
        }
    }

    post {
        success {
            echo 'Employee Portal pipeline completed successfully.'
        }

        failure {
            echo 'Pipeline failed. Check the failed stage console output.'
        }

        always {
            echo 'Pipeline execution finished.'
        }
    }
}
