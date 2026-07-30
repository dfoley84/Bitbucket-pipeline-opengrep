FROM python:3.14-slim
SHELL ["/bin/bash", "-o", "pipefail", "-c"]

COPY --from=ghcr.io/astral-sh/uv:latest /uv /usr/local/bin/uv

RUN apt-get update && apt-get install -y --no-install-recommends \
    git \
    curl \
    ca-certificates \
    bash \
    && rm -rf /var/lib/apt/lists/*

RUN curl -fsSL https://raw.githubusercontent.com/opengrep/opengrep/main/install.sh | bash
ENV PATH="/root/.opengrep/cli/latest:${PATH}"

WORKDIR /app
COPY pyproject.toml uv.lock* ./
RUN uv sync --no-dev --no-install-project
ENV PATH="/app/.venv/bin:${PATH}"

WORKDIR /
COPY pipe.sh run_scan.sh pr_comment.py ./
RUN chmod +x /pipe.sh /run_scan.sh

ENTRYPOINT ["/pipe.sh"]