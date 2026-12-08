FROM zenika/terraform-aws-cli:latest

USER root

RUN apk add --no-cache \
    bash \
    git \
    jq \
    curl

WORKDIR /workspace
