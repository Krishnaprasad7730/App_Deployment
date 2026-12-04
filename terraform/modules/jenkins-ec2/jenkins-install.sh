#!/bin/bash

set -euxo pipefail

# Update system packages
dnf update -y

# Install Java 21, Git, Docker and utilities
dnf install -y \
    java-21-amazon-corretto \
    fontconfig \
    git \
    docker \
    wget \
    curl

# Verify Java installation
java -version

# Configure Jenkins LTS repository
wget -O /etc/yum.repos.d/jenkins.repo \
    https://pkg.jenkins.io/rpm-stable/jenkins.repo

# Import current Jenkins repository signing key
rpm --import https://pkg.jenkins.io/rpm-stable/jenkins.io-2026.key

# Install Jenkins
dnf install -y jenkins

# Reload systemd
systemctl daemon-reload

# Enable and start Docker
systemctl enable --now docker

# Allow Jenkins to use Docker
usermod -aG docker jenkins

# Enable and start Jenkins
systemctl enable --now jenkins

# Verify services
systemctl is-active docker
systemctl is-active jenkins

echo "Jenkins installation completed successfully"