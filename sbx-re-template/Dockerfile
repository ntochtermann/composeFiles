# syntax=docker/dockerfile:1
# sbx sandbox template: Ghidra + Kuna + REA (Reverse Engineer Anything) MCP
# Build (Claude Code):  docker build -t docker.io/<namespace>/sbx-re-template:v1 .
# Build (OpenCode):     docker build --build-arg BASE_IMAGE=docker.io/docker/sandbox-templates:opencode \
#                         -t docker.io/<namespace>/sbx-re-opencode:v1 .
# Run:    sbx run claude  --template docker.io/<namespace>/sbx-re-template:v1
#         sbx run opencode --template docker.io/<namespace>/sbx-re-opencode:v1
# The base image must match the agent passed to `sbx run` (the image must contain that agent's CLI).
ARG BASE_IMAGE=docker.io/docker/sandbox-templates:claude-code-docker
FROM ${BASE_IMAGE}

ARG GHIDRA_VERSION=12.1.4
ARG KUNA_REPO=Noelo-Lab/kuna
ARG SWAP_DECOMPILER=true

USER root

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        ca-certificates \
        curl \
        jq \
        unzip \
        file \
        binutils \
        procps \
        openjdk-21-jdk-headless \
    && rm -rf /var/lib/apt/lists/*

RUN GHIDRA_ZIP_URL=$(curl -fsSL "https://api.github.com/repos/NationalSecurityAgency/ghidra/releases/tags/Ghidra_${GHIDRA_VERSION}_build" \
        | jq -r '.assets[] | select(.name | startswith("ghidra_") and endswith(".zip") and (test("source"; "i") | not)) | .browser_download_url') \
    && curl -fsSL -o /tmp/ghidra.zip "$GHIDRA_ZIP_URL" \
    && unzip -q /tmp/ghidra.zip -d /opt \
    && rm /tmp/ghidra.zip \
    && ln -sfn "/opt/ghidra_${GHIDRA_VERSION}_PUBLIC" /opt/ghidra \
    && test -x /opt/ghidra/support/analyzeHeadless

ENV GHIDRA_INSTALL_DIR=/opt/ghidra
ENV JAVA_HOME=/usr/lib/jvm/java-21-openjdk-amd64
ENV PATH="${JAVA_HOME}/bin:${PATH}"

RUN set -eu; \
    ARCH=$(uname -m); \
    KUNA_URL=$(curl -fsSL "https://api.github.com/repos/${KUNA_REPO}/releases/latest" \
        | jq -r --arg a "$ARCH" '[.assets[]
            | select((.name | ascii_downcase | contains("linux")) and (.name | ascii_downcase | contains($a | ascii_downcase)))
            | select((.name | ascii_downcase | test("specs|kunadecompiler")) | not)
            | .browser_download_url][0]'); \
    curl -fsSL -o /tmp/kuna.dl "$KUNA_URL"; \
    case "$KUNA_URL" in \
      *.tar.gz|*.tgz) mkdir -p /tmp/kuna && tar -xzf /tmp/kuna.dl -C /tmp/kuna \
        && find /tmp/kuna -type f -name kuna -exec install -m755 {} /usr/local/bin/kuna \; ;; \
      *.zip) mkdir -p /tmp/kuna && unzip -q /tmp/kuna.dl -d /tmp/kuna \
        && find /tmp/kuna -type f -name kuna -exec install -m755 {} /usr/local/bin/kuna \; ;; \
      *) install -m755 /tmp/kuna.dl /usr/local/bin/kuna ;; \
    esac; \
    rm -rf /tmp/kuna /tmp/kuna.dl; \
    test -x /usr/local/bin/kuna

RUN if [ "$SWAP_DECOMPILER" = "true" ]; then \
      DEC_DIR="$GHIDRA_INSTALL_DIR/Ghidra/Features/Decompiler/os/linux_x86_64"; \
      if [ "$(uname -m)" = "aarch64" ]; then DEC_DIR="$GHIDRA_INSTALL_DIR/Ghidra/Features/Decompiler/os/linux_arm_64"; fi; \
      cp "$DEC_DIR/decompile" "$DEC_DIR/decompile.ghidra.orig" \
      && install -m755 /usr/local/bin/kuna "$DEC_DIR/decompile"; \
    fi

RUN if ! command -v npm >/dev/null 2>&1; then \
      apt-get update && apt-get install -y --no-install-recommends nodejs npm && rm -rf /var/lib/apt/lists/*; \
    fi \
    && npm install --global rea-agents

USER agent
