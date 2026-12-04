#!/bin/bash

set -euxo pipefail

# Update packages
dnf update -y

# Install Java, Git, Docker and utilities
dnf install -y \
    java-21-amazon-corretto \
    git \
    docker \
    wget \
    curl

# Configure Jenkins repository
wget -O /etc/yum.repos.d/jenkins.repo \
    https://pkg.jenkins.io/rpm-stable/jenkins.repo

rpm --import https://pkg.jenkins.io/rpm-stable/jenkins.io-2023.key

# Install Jenkins
dnf install -y jenkins

# Enable Docker
systemctl enable docker
systemctl start docker

# Allow Jenkins to use Docker
usermod -aG docker jenkins

# Enable Jenkins
systemctl enable jenkins
systemctl start jenkins
