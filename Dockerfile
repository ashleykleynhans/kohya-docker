# Stage 1: Base Image
ARG BASE_IMAGE=ashleykza/runpod-base:2.7.2-python3.11-cuda12.8.1-torch2.11.0
FROM ${BASE_IMAGE} AS base

SHELL ["/bin/bash", "-o", "pipefail", "-c"]
ENV DEBIAN_FRONTEND=noninteractive \
    TZ=Europe/London \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=on \
    SHELL=/bin/bash

# Install uv, which is the only supported Kohya_ss install path since v27
COPY --from=ghcr.io/astral-sh/uv:0.13.14 /uv /uvx /bin/

# Create workspace working directory
WORKDIR /

# Stage 2: Kohya_ss Installation
FROM base AS kohya-install
ARG KOHYA_VERSION
RUN git clone https://github.com/bmaltais/kohya_ss.git /kohya_ss && \
    cd /kohya_ss && \
    git checkout ${KOHYA_VERSION} && \
    git submodule update --init --recursive

# Kohya_ss v27 or later installs its dependencies with uv, using the
# pyproject.toml and uv.lock files shipped in the repo.
ENV UV_PROJECT_ENVIRONMENT=/venv \
    VIRTUAL_ENV=/venv \
    UV_LINK_MODE=copy \
    UV_PYTHON_DOWNLOADS=0 \
    UV_INDEX=https://download.pytorch.org/whl/cu128

WORKDIR /kohya_ss
COPY --chmod=755 kohya_ss/gui.sh ./

RUN uv venv --system-site-packages /venv

# Install the largest dependencies first so they get their own layer
RUN uv pip install --no-deps \
    torch==2.11.0+cu128 \
    "triton>=3.1.0" \
    onnxruntime-gpu==1.26.0

RUN uv sync --frozen --no-dev --no-install-project --no-editable

# Drop the uv cache, it is not needed at runtime
RUN rm -rf /root/.cache/uv

# Stage 3: Application Manager Installation
FROM kohya-install AS appmanager-install
ARG APP_MANAGER_VERSION
WORKDIR /
RUN git clone https://github.com/ashleykleynhans/app-manager.git /app-manager && \
    cd /app-manager && \
    git checkout tags/${APP_MANAGER_VERSION} && \
    npm install
COPY app-manager/config.json /app-manager/public/config.json
COPY --chmod=755 app-manager/*.sh /app-manager/scripts/

# Stage 5: Finalise Image
FROM appmanager-install AS final

# Remove existing SSH host keys
RUN rm -f /etc/ssh/ssh_host_*

# NGINX Proxy
COPY nginx/nginx.conf /etc/nginx/nginx.conf

# Set template version
ARG RELEASE
ENV TEMPLATE_VERSION=${RELEASE}

# Use the Kohya_ss environment by default
ENV PATH="/venv/bin:${PATH}"

# Kohya_ss v27.1.0 and later bind the GUI's TensorBoard to the --listen address.
# Keep that one on localhost; the image's own TensorBoard on port 6066 is the one
# exposed through the Runpod proxy.
ENV TENSORBOARD_HOST=127.0.0.1

# Copy the scripts
COPY --chmod=755 scripts/* ./

# Copy the accelerate configuration
COPY kohya_ss/accelerate.yaml ./

# Start the container
SHELL ["/bin/bash", "--login", "-c"]
CMD [ "/start.sh" ]
