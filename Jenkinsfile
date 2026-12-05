pipeline {
    agent any
    

    environment {
        AWS_REGION     = 'ap-south-2'
        ECR_REPOSITORY = 'employee-portal-poc'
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

                    env.SKIP_CI = commitMessage.startsWith(
                        'Update Employee Portal image to '
                    ) ? 'true' : 'false'

                    if (env.SKIP_CI == 'true') {
                        echo 'GitOps-only commit detected. Skipping CI.'
                    }
                }
            }
        }

        stage('Validate') {
            when {
                expression { env.SKIP_CI != 'true' }
            }

            steps {
                sh '''
                    set -e

                    echo "Validating project files..."

                    test -f Dockerfile
                    test -f app/index.html
                    test -f nginx/default.conf
                    test -f charts/employee-portal/Chart.yaml
                    test -d tests

                    echo "Project validation successful"
                '''
            }
        }

        stage('Run Tests') {
            when {
                expression { env.SKIP_CI != 'true' }
            }

            steps {
                sh '''
                    set -e

                    echo "Creating Python virtual environment..."

                    python3 -m venv .venv

                    echo "Installing pytest..."

                    .venv/bin/python -m pip install --upgrade pip
                    .venv/bin/python -m pip install pytest

                    echo "Running application tests..."

                    .venv/bin/python -m pytest tests/ -v
                '''
            }
        }

        stage('Build Docker Image') {
            when {
                expression { env.SKIP_CI != 'true' }
            }

            steps {
                script {
                    env.IMAGE_TAG = sh(
                    script: 'git rev-parse --short=7 HEAD',
                    returnStdout: true
            ).trim()
                }

                sh '''
                    set -e

                    echo "Building Employee Portal Docker image..."

                    docker build \
                      -t employee-portal:${IMAGE_TAG} .

                    echo "Docker image built successfully"
                '''
            }
        }

        stage('Push to Amazon ECR') {
            when {
                expression { env.SKIP_CI != 'true' }
            }

            steps {
                script {
                    env.ECR_URI = sh(
                        script: """
                            aws ecr describe-repositories \
                              --repository-names ${ECR_REPOSITORY} \
                              --region ${AWS_REGION} \
                              --query 'repositories[0].repositoryUri' \
                              --output text
                        """,
                        returnStdout: true
                    ).trim()
                }

                sh '''
                    set -e

                    echo "Checking whether image tag already exists..."

                    if aws ecr describe-images \
                        --repository-name "$ECR_REPOSITORY" \
                        --image-ids imageTag="$IMAGE_TAG" \
                        --region "$AWS_REGION" >/dev/null 2>&1; then

                        echo "Image tag already exists in ECR. Skipping push."

                    else

                        echo "Logging in to Amazon ECR..."

                        ECR_REGISTRY=$(echo "$ECR_URI" | cut -d/ -f1)

                        aws ecr get-login-password \
                          --region "$AWS_REGION" |
                        docker login \
                          --username AWS \
                          --password-stdin "$ECR_REGISTRY"

                        echo "Tagging Docker image..."

                        docker tag \
                          employee-portal:${IMAGE_TAG} \
                          ${ECR_URI}:${IMAGE_TAG}

                        echo "Pushing image to ECR..."

                        docker push ${ECR_URI}:${IMAGE_TAG}
                    fi

                    echo "ECR stage completed"
                '''
            }
        }

        stage('Update GitOps Image Tag') {
            when {
                expression { env.SKIP_CI != 'true' }
            }

            steps {
                withCredentials([
                    string(
                        credentialsId: 'github-token',
                        variable: 'GITHUB_TOKEN'
                    )
                ]) {
                    sh '''
                        set -eu

                        echo "Updating Helm chart image configuration..."

                        sed -i "s|^  repository:.*|  repository: ${ECR_URI}|" \
                          charts/employee-portal/values.yaml

                        sed -i "s|^  tag:.*|  tag: ${IMAGE_TAG}|" \
                          charts/employee-portal/values.yaml

                        git config user.name "Krishnaprasad7730"
                        git config user.email "karanamkrishna7730@gmail.com"

                        git add charts/employee-portal/values.yaml

                        if git diff --cached --quiet; then
                            echo "No GitOps changes detected"
                            exit 0
                        fi

                        git commit -m "Update Employee Portal image to ${IMAGE_TAG}"

                        ASKPASS_SCRIPT=$(mktemp)

                        trap 'rm -f "$ASKPASS_SCRIPT"' EXIT

                        cat > "$ASKPASS_SCRIPT" <<'EOF'
#!/bin/sh
case "$1" in
    *Username*) echo "x-access-token" ;;
    *Password*) echo "$GITHUB_TOKEN" ;;
esac
EOF

                        chmod 700 "$ASKPASS_SCRIPT"

                        GIT_ASKPASS="$ASKPASS_SCRIPT" \
                        GIT_TERMINAL_PROMPT=0 \
                        git push \
                          "https://github.com/Krishnaprasad7730/employee-portal-poc.git" \
                          HEAD:main

                        echo "GitOps repository updated successfully"
                    '''
                }
            }
        }
    }

    post {
        success {
            echo 'CI pipeline completed successfully!'
        }

        failure {
            echo 'CI pipeline failed. Check the stage logs.'
        }
    }
}
