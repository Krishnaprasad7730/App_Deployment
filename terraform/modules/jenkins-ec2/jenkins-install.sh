#!/bin/bash

set -euxo pipefail

# Update system packages
dnf update -y

# Install required packages
dnf install -y \
    java-21-amazon-corretto \
    fontconfig \
    git \
    docker \
    wget \
    curl \
    unzip \
    python3 \
    python3-pip

# Install AWS CLI v2
curl -fsSL \
    "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" \
    -o /tmp/awscliv2.zip

unzip -q /tmp/awscliv2.zip -d /tmp

/tmp/aws/install

# Verify installations
java -version
python3 --version
aws --version
git --version
docker --version

# Configure Jenkins repository
wget -O /etc/yum.repos.d/jenkins.repo \
    https://pkg.jenkins.io/rpm-stable/jenkins.repo

rpm --import https://pkg.jenkins.io/rpm-stable/jenkins.io-2026.key

# Install Jenkins
dnf install -y jenkins

# Start Docker
systemctl enable --now docker

# Give Jenkins Docker access
usermod -aG docker jenkins

# Start Jenkins
systemctl daemon-reload
systemctl enable --now jenkins

# Verify services
systemctl is-active docker
systemctl is-active jenkins

echo "Jenkins installation completed successfully"
