```groovy
pipeline {
    agent any

    options {
        skipDefaultCheckout(true)
    }

    parameters {
        string(
            name: 'AWS_REGION',
            defaultValue: 'ap-south-2',
            description: 'AWS region'
        )

        string(
            name: 'AWS_ACCOUNT_ID',
            defaultValue: '597631670041',
            description: 'AWS account ID'
        )

        string(
            name: 'ECR_REPOSITORY',
            defaultValue: 'employee-portal-poc',
            description: 'Amazon ECR repository name'
        )
    }

    environment {
        SKIP_CI       = 'false'
        RUN_TERRAFORM = 'false'
        RUN_APP       = 'false'
        ECR_AVAILABLE = 'false'
    }

    stages {

        // --------------------------------------------------
        // 1. CHECKOUT AND CHANGE DETECTION
        // --------------------------------------------------

        stage('Checkout') {
            steps {
                checkout scm

                script {
                    def commitMessage = sh(
                        script: 'git log -1 --pretty=%s',
                        returnStdout: true
                    ).trim()

                    env.SKIP_CI = commitMessage.startsWith(
                        'Update Employee Portal image to '
                    ) ? 'true' : 'false'

                    if (env.SKIP_CI == 'true') {
                        echo 'GitOps image-tag commit detected. Skipping CI.'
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
                            echo 'No changelog available. Running both workflows safely.'
                            env.RUN_TERRAFORM = 'true'
                            env.RUN_APP = 'true'
                        } else {
                            echo 'Changed files:'

                            changedFiles.each {
                                echo " - ${it}"
                            }

                            env.RUN_TERRAFORM = changedFiles.any {
                                it.startsWith('terraform/')
                            } ? 'true' : 'false'

                            env.RUN_APP = changedFiles.any {
                                it == 'Dockerfile' ||
                                it.startsWith('app/') ||
                                it.startsWith('nginx/') ||
                                it.startsWith('tests/') ||
                                it == 'requirements.txt' ||
                                it.startsWith('requirements-') ||
                                it == 'pyproject.toml' ||
                                it == 'poetry.lock' ||
                                it == 'package.json' ||
                                it == 'package-lock.json' ||
                                it == 'sonar-project.properties'
                            } ? 'true' : 'false'
                        }
                    }

                    echo "AWS Region: ${params.AWS_REGION}"
                    echo "AWS Account ID: ${params.AWS_ACCOUNT_ID}"
                    echo "ECR Repository: ${params.ECR_REPOSITORY}"
                    echo "SKIP_CI: ${env.SKIP_CI}"
                    echo "RUN_TERRAFORM: ${env.RUN_TERRAFORM}"
                    echo "RUN_APP: ${env.RUN_APP}"
                }
            }
        }

        // --------------------------------------------------
        // 2. TERRAFORM VALIDATION
        // --------------------------------------------------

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

                    echo "Checking Terraform formatting..."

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

                    echo "Terraform validation completed successfully."
                '''
            }
        }

        // --------------------------------------------------
        // 3. APPLICATION FILE VALIDATION
        // --------------------------------------------------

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
                    test -f sonar-project.properties
                    test -d tests

                    echo "Application files validation successful."
                '''
            }
        }

        // --------------------------------------------------
        // 4. APPLICATION TESTS
        // --------------------------------------------------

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

        // --------------------------------------------------
        // 5. GITLEAKS SECRET SCAN
        // --------------------------------------------------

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

                    echo "Gitleaks scan successful."
                '''
            }
        }

        // --------------------------------------------------
        // 6. SONARQUBE ANALYSIS
        // --------------------------------------------------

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

        // --------------------------------------------------
        // 7. BUILD DOCKER IMAGE
        // --------------------------------------------------

        stage('Build Docker Image') {
            when {
                expression {
                    env.SKIP_CI != 'true' &&
                    env.RUN_APP == 'true'
                }
            }

            steps {
                script {
                    env.IMAGE_TAG = sh(
                        script: 'git rev-parse --short=7 HEAD',
                        returnStdout: true
                    ).trim()

                    sh """
                        set -e

                        docker build \
                            --pull \
                            -t employee-portal:${env.IMAGE_TAG} \
                            .
                    """
                }
            }
        }

        // --------------------------------------------------
        // 8. TRIVY IMAGE SECURITY SCAN
        // --------------------------------------------------

        stage('Trivy Image Security Scan') {
            when {
                expression {
                    env.SKIP_CI != 'true' &&
                    env.RUN_APP == 'true'
                }
            }

            steps {
                sh """
                    set -e

                    mkdir -p /var/lib/jenkins/.cache/trivy

                    trivy \
                        --cache-dir /var/lib/jenkins/.cache/trivy \
                        image \
                        --exit-code 1 \
                        --severity HIGH,CRITICAL \
                        --ignore-unfixed \
                        employee-portal:${env.IMAGE_TAG}
                """
            }
        }

        // --------------------------------------------------
        // 9. PUSH IMAGE TO AMAZON ECR
        // --------------------------------------------------

        stage('Push to Amazon ECR') {
            when {
                expression {
                    env.SKIP_CI != 'true' &&
                    env.RUN_APP == 'true'
                }
            }

            steps {
                script {
                    def describeStatus = sh(
                        script: """
                            aws ecr describe-repositories \
                                --repository-names '${params.ECR_REPOSITORY}' \
                                --region '${params.AWS_REGION}' \
                                > /tmp/ecr-repository-check.json \
                                2> /tmp/ecr-repository-check-error.txt
                        """,
                        returnStatus: true
                    )

                    if (describeStatus != 0) {
                        def errorMessage = readFile(
                            '/tmp/ecr-repository-check-error.txt'
                        )

                        if (errorMessage.contains('RepositoryNotFoundException')) {
                            env.ECR_AVAILABLE = 'false'

                            echo 'ECR repository does not exist. Skipping image push until Terraform creates it.'
                        } else {
                            error("Unable to check ECR repository: ${errorMessage}")
                        }
                    } else {
                        env.ECR_AVAILABLE = 'true'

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

                        if (!env.ECR_URI.startsWith("${params.AWS_ACCOUNT_ID}.dkr.ecr.")) {
                            error('ECR repository account ID does not match the configured AWS account ID.')
                        }

                        sh """
                            set -e

                            aws ecr get-login-password \
                                --region '${params.AWS_REGION}' |
                                docker login \
                                    --username AWS \
                                    --password-stdin '${env.ECR_URI}'

                            docker tag \
                                employee-portal:${env.IMAGE_TAG} \
                                '${env.ECR_URI}:${env.IMAGE_TAG}'

                            docker push \
                                '${env.ECR_URI}:${env.IMAGE_TAG}'
                        """

                        echo 'Docker image pushed successfully to ECR.'
                    }
                }
            }
        }

        // --------------------------------------------------
        // 10. UPDATE HELM VALUES FOR GITOPS
        // --------------------------------------------------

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
    r"(?m)^(\s*repository:\s*).*$",
    lambda match: match.group(1) + repository,
    content,
    count=1
)

content, tag_count = re.subn(
    r"(?m)^(\s*tag:\s*).*$",
    lambda match: match.group(1) + '"' + image_tag + '"',
    content,
    count=1
)

if repo_count != 1 or tag_count != 1:
    sys.exit(
        "Could not find exactly one image repository and tag entry. "
        "Check charts/employee-portal/values.yaml."
    )

values_file.write_text(content)

print("Helm image repository and tag updated.")
PY

                        git config user.name "Krishnaprasad7730"
                        git config user.email "karanamkrishna7730@gmail.com"

                        git add "$VALUES_FILE"

                        if git diff --cached --quiet; then
                            echo "No Helm image changes to commit."
                            exit 0
                        fi

                        git commit -m "Update Employee Portal image to ${IMAGE_TAG}"

                        ASKPASS_SCRIPT="$WORKSPACE/.git-askpass.sh"

                        cat > "$ASKPASS_SCRIPT" <<'EOF'
#!/bin/sh
case "$1" in
    *Username*) printf '%s\n' "Krishnaprasad7730" ;;
    *Password*) printf '%s\n' "$GITHUB_TOKEN" ;;
esac
EOF

                        chmod 700 "$ASKPASS_SCRIPT"

                        trap 'rm -f "$ASKPASS_SCRIPT"' EXIT

                        GIT_ASKPASS="$ASKPASS_SCRIPT" \
                        GIT_TERMINAL_PROMPT=0 \
                        git push \
                            https://github.com/Krishnaprasad7730/App_Deployment.git \
                            HEAD:main

                        echo "GitOps image update pushed successfully."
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
            echo 'Employee Portal pipeline failed. Check the failed stage logs.'
        }

        always {
            echo 'Pipeline execution finished.'
        }
    }
}
```
