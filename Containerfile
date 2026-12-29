# OCI image for gbrain — packages the self-contained binary built by
# scripts/build.sh. The binary is statically linked (bun build --compile),
# so the runtime image only needs CA certs and timezone data.
#
# Build: podman build -t ghcr.io/corv89/gbrain:latest -f Containerfile .

FROM quay.io/fedora/fedora-minimal:latest

# CA certs for HTTPS (LLM providers, Postgres over TLS) and timezone data.
RUN microdnf install -y ca-certificates tzdata && microdnf clean all

# The self-contained gbrain binary from scripts/build.sh.
COPY bin/gbrain /usr/local/bin/gbrain

# Non-root user for running the MCP server.
RUN microdnf install -y shadow-utils && \
    useradd --system --uid 65534 --no-create-home --shell /sbin/nologin gbrain && \
    microdnf clean all

USER 65534:65534
WORKDIR /data
VOLUME ["/data"]
EXPOSE 8000

ENV GBRAIN_NO_AUTOPILOT_INSTALL=1

ENTRYPOINT ["/usr/local/bin/gbrain"]
CMD ["--help"]

LABEL org.opencontainers.image.source="https://github.com/corv89/gbrain-nix" \
      org.opencontainers.image.upstream="https://github.com/garrytan/gbrain" \
      org.opencontainers.image.description="GBrain — Postgres-native knowledge graph memory for AI agents"
