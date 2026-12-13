# Jenkins inbound agent with Java 21, pinned by digest.
# Build from the jenkins-platform folder:  docker build -f agent/Dockerfile .
FROM jenkins/inbound-agent@sha256:7b2298c381fdecb6b197976079e5b7383b9a80a07830ac5be606e2e1fc9bb990

USER root

# git to check out code, curl and unzip to install the AWS CLI, jq to read JSON.
RUN apt-get update \
 && apt-get install -y --no-install-recommends git curl unzip jq \
 && rm -rf /var/lib/apt/lists/*

# AWS CLI, with the version pinned.
ARG AWSCLI_VERSION=2.43.7
RUN curl -fsSL "https://awscli.amazonaws.com/awscli-exe-linux-x86_64-${AWSCLI_VERSION}.zip" -o /tmp/awscli.zip \
 && unzip -q /tmp/awscli.zip -d /tmp \
 && /tmp/aws/install \
 && rm -rf /tmp/aws /tmp/awscli.zip

USER jenkins
