pipeline {
    agent any

    options {
        skipDefaultCheckout(true)
        disableConcurrentBuilds()
        timestamps()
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
            description: 'ECR repository'
        )
    }

    environment {
        PROJECT_NAME = 'employee-portal'
    }

    stages {

        // 1. CHECKOUT

        stage('Checkout') {
            steps {
                checkout scm

                script {
                    echo "Checkout successful."
                    echo "Commit: ${env.GIT_COMMIT}"
                    echo "Branch: ${env.GIT_BRANCH}"
                }
            }
        }

        // 2. UNIT TESTS

        stage('Unit Tests') {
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

        // 3. SONARQUBE ANALYSIS

        stage('SonarQube Analysis') {
            steps {
                script {
                    def scannerHome = tool 'SonarScanner'

                    withSonarQubeEnv('SonarQubeLocal') {
                        withEnv(["SCANNER_HOME=${scannerHome}"]) {
                            sh '''
                                set -e

                                echo "Starting SonarQube analysis..."

                                "$SCANNER_HOME/bin/sonar-scanner" \
                                    -Dsonar.token="$SONAR_AUTH_TOKEN"

                                echo "SonarQube analysis completed."
                            '''
                        }
                    }
                }
            }
        }

        // 4. QUALITY GATE

        stage('Quality Gate') {
            steps {
                timeout(time: 10, unit: 'MINUTES') {
                    waitForQualityGate abortPipeline: true
                }
            }
        }

        // 5. DOCKER BUILD

        stage('Build Docker Image') {
            steps {
                script {
                    env.IMAGE_TAG = sh(
                        script: '''
                            find Dockerfile app nginx \
                                -type f -print0 |
                            sort -z |
                            xargs -0 sha256sum |
                            sha256sum |
                            cut -c1-12
                        ''',
                        returnStdout: true
                    ).trim()

                    env.ECR_REGISTRY =
                        "${params.AWS_ACCOUNT_ID}.dkr.ecr.${params.AWS_REGION}.amazonaws.com"

                    env.IMAGE_URI =
                        "${env.ECR_REGISTRY}/${params.ECR_REPOSITORY}:${env.IMAGE_TAG}"

                    echo "Building image: ${env.IMAGE_URI}"

                    sh '''
                        set -e

                        docker build \
                            --pull \
                            -t "$IMAGE_URI" \
                            .
                    '''
                }
            }
        }

        // 6. TRIVY SECURITY SCAN

        stage('Trivy Image Security Scan') {
            steps {
                sh '''
                    set -e

                    trivy image \
                        --exit-code 1 \
                        --severity HIGH,CRITICAL \
                        --ignore-unfixed \
                        "$IMAGE_URI"

                    echo "Trivy security scan successful."
                '''
            }
        }

        // 7. PUSH IMAGE TO AMAZON ECR

        stage('Push to Amazon ECR') {
            steps {
                script {
                    def branch = (
                        env.BRANCH_NAME ?: env.GIT_BRANCH ?: 'origin/main'
                    ).replaceFirst(/^origin\\//, '')

                    if (branch != 'main') {
                        echo "ECR publishing skipped for branch: ${branch}"
                    } else {
                        sh '''
                            set -e

                            echo "Checking AWS identity..."
                            aws sts get-caller-identity

                            echo "Logging into Amazon ECR..."

                            aws ecr get-login-password \
                                --region "$AWS_REGION" |
                            docker login \
                                --username AWS \
                                --password-stdin "$ECR_REGISTRY"

                            aws ecr describe-repositories \
                                --repository-names "$ECR_REPOSITORY" \
                                --region "$AWS_REGION" \
                                >/dev/null

                            if aws ecr describe-images \
                                --repository-name "$ECR_REPOSITORY" \
                                --image-ids imageTag="$IMAGE_TAG" \
                                --region "$AWS_REGION" \
                                >/dev/null 2>&1
                            then
                                echo "Image tag already exists."
                                echo "Skipping duplicate push."
                            else
                                docker push "$IMAGE_URI"
                                echo "Image pushed successfully."
                            fi
                        '''
                    }
                }
            }
        }

        // 8. UPDATE GITOPS HELM VALUES

        stage('Update GitOps Image Tag') {
            steps {
                script {
                    def branch = (
                        env.BRANCH_NAME ?: env.GIT_BRANCH ?: 'origin/main'
                    ).replaceFirst(/^origin\\//, '')

                    if (branch != 'main') {
                        echo "GitOps update skipped for branch: ${branch}"
                    } else {
                        withCredentials([
                            string(
                                credentialsId: 'github-token',
                                variable: 'GITHUB_TOKEN'
                            )
                        ]) {
                            sh '''
                                set -e

                                VALUES_FILE="charts/employee-portal/values.yaml"

                                echo "Updating Helm image configuration..."

                                python3 - \
                                    "$ECR_REGISTRY/$ECR_REPOSITORY" \
                                    "$IMAGE_TAG" \
                                    "$VALUES_FILE" <<'PY'

import sys
from pathlib import Path

repository = sys.argv[1]
tag = sys.argv[2]
path = Path(sys.argv[3])

lines = path.read_text().splitlines()

image_index = next(
    (i for i, line in enumerate(lines)
     if line.strip() == "image:"),
    None
)

if image_index is None:
    raise SystemExit("Image section not found in values.yaml")

repository_found = False
tag_found = False

for i in range(image_index + 1, len(lines)):
    line = lines[i]

    if line.strip() and not line.startswith((" ", "\\t")):
        break

    stripped = line.strip()

    if stripped.startswith("repository:"):
        indent = line[:len(line) - len(line.lstrip())]
        lines[i] = f"{indent}repository: {repository}"
        repository_found = True

    elif stripped.startswith("tag:"):
        indent = line[:len(line) - len(line.lstrip())]
        lines[i] = f'{indent}tag: "{tag}"'
        tag_found = True

if not repository_found or not tag_found:
    raise SystemExit("Image repository or tag field not found")

path.write_text("\\n".join(lines) + "\\n")

print("Helm image configuration updated.")

PY

                                git config user.name "Krishnaprasad"
                                git config user.email "karanamkrishna7730@gmail.com"

                                if git diff --quiet -- "$VALUES_FILE"
                                then
                                    echo "GitOps values already up to date."
                                    exit 0
                                fi

                                git add "$VALUES_FILE"

                                git commit \
                                    -m "Update Employee Portal image to $IMAGE_TAG"

                                cat > "$WORKSPACE/.git-askpass" <<'ASKPASS'
#!/bin/sh

case "$1" in
    *Username*)
        printf '%s\\n' "x-access-token"
        ;;
    *Password*)
        printf '%s\\n' "$GITHUB_TOKEN"
        ;;
esac
ASKPASS

                                chmod 700 "$WORKSPACE/.git-askpass"

                                trap 'rm -f "$WORKSPACE/.git-askpass"' EXIT

                                GIT_ASKPASS="$WORKSPACE/.git-askpass" \
                                GIT_TERMINAL_PROMPT=0 \
                                git push origin HEAD:main

                                echo "GitOps update pushed successfully."
                            '''
                        }
                    }
                }
            }
        }
    }

    // POST ACTIONS

    post {
        success {
            echo 'Employee Portal CI/CD pipeline completed successfully.'
        }

        failure {
            echo 'Pipeline failed. Check the failed stage and console output.'
        }

        always {
            echo 'Pipeline execution finished.'
        }
    }
}
