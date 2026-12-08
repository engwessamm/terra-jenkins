FROM zenika/terraform-aws-cli:latest

USER root

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        bash \
        git \
        jq \
        curl \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /workspace
