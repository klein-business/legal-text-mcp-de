FROM python:3.13-slim@sha256:168d3a5d10f2152f8e8d77b6843ac82c22a846cfefeef7afdf9aa630404e82a7

# Required by the official MCP Registry for OCI-package verification.
# The label must match the `name` field in server.json. Used by the
# registry to validate the OCI image really belongs to this MCP server.
LABEL io.modelcontextprotocol.server.name="io.github.klein-business/legal-text-mcp-de"

COPY --from=ghcr.io/astral-sh/uv:0.11.14 /uv /uvx /bin/

WORKDIR /app

COPY pyproject.toml uv.lock README.md ./
COPY src/legal_text_mcp_de ./src/legal_text_mcp_de

RUN uv sync --frozen --no-dev --no-group prepare-data --no-group docs --compile-bytecode

# Non-root user
RUN groupadd --system --gid 10001 app && \
    useradd --system --uid 10001 --gid app --no-create-home --shell /usr/sbin/nologin app && \
    chown -R 10001:10001 /app
USER 10001:10001

ENV UV_CACHE_DIR=/tmp/uv-cache
ENV DATASET_PATH=/data/legal-texts
ENV STRICT_STARTUP=true
ENV HOST=0.0.0.0
ENV PORT=8001

# Healthcheck against /health
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
  CMD python -c "import urllib.request; urllib.request.urlopen('http://localhost:8001/health', timeout=2)" || exit 1

CMD ["uv", "run", "--frozen", "--no-sync", "legal-text-mcp-de", "serve"]
