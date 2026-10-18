# =============================================================================
# Custom Cowrie SSH Honeypot Dockerfile (Built from Scratch)
# =============================================================================

# Step 1: Base image using Debian Bookworm Slim with Python 3.11
FROM python:3.11-slim-bookworm

LABEL maintainer="Cybersecurity Honeypot Project"
LABEL description="Custom Cowrie SSH Honeypot for Threat Intelligence Gathering"

# Environment variables
ENV DEBIAN_FRONTEND=noninteractive \
    PYTHONUNBUFFERED=1 \
    COWRIE_USER=cowrie \
    COWRIE_GROUP=cowrie \
    COWRIE_UID=1000 \
    COWRIE_GID=1000 \
    COWRIE_HOME=/home/cowrie

# Step 2: Install system build packages, networking tools & cryptographic libraries
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    ca-certificates \
    curl \
    git \
    libffi-dev \
    libssl-dev \
    procps \
    python3-dev \
 && rm -rf /var/lib/apt/lists/*

# Step 3: Create dedicated unprivileged 'cowrie' user (Security Best Practice)
RUN groupadd -g ${COWRIE_GID} ${COWRIE_GROUP} && \
    useradd -u ${COWRIE_UID} -g ${COWRIE_GROUP} -d ${COWRIE_HOME} -m -s /bin/bash ${COWRIE_USER}

# Step 4: Switch to non-root user
USER ${COWRIE_USER}:${COWRIE_GROUP}
WORKDIR ${COWRIE_HOME}

# Step 5: Clone the official Cowrie honeypot repository
RUN git clone --depth=1 https://github.com/cowrie/cowrie.git cowrie-git

WORKDIR ${COWRIE_HOME}/cowrie-git

# Step 6: Set up isolated Python virtual environment & install Cowrie dependencies
RUN python3 -m venv cowrie-env && \
    . cowrie-env/bin/activate && \
    pip install --no-cache-dir --upgrade pip setuptools wheel && \
    pip install --no-cache-dir .

# Step 7: Create directories for runtime data, logs, downloads & TTY keystroke replays
RUN mkdir -p var/run var/log/cowrie var/lib/cowrie/downloads var/lib/cowrie/tty etc

# Step 8: Copy custom configuration file
COPY --chown=${COWRIE_USER}:${COWRIE_GROUP} etc/cowrie.cfg etc/cowrie.cfg

# Step 9: Configure execution environment
ENV PATH="${COWRIE_HOME}/cowrie-git/cowrie-env/bin:${PATH}"
ENV COWRIE_STDOUT="yes"

# Decoy SSH port
EXPOSE 2222

# Launch Cowrie (COWRIE_STDOUT=yes automatically sets foreground mode -n)
CMD ["cowrie", "start"]
