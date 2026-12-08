FROM zenika/terraform-aws-cli:latest

USER root

RUN sed -i 's|http://deb\.debian\.org|https://deb.debian.org|g; s|http://security\.debian\.org|https://security.debian.org|g' /etc/apt/sources.list /etc/apt/sources.list.d/* 2>/dev/null || true \
    && apt-get update \
    && apt-get install -y --no-install-recommends \
        ca-certificates \
        bash \
        git \
        jq \
        curl \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /workspace
