# OCI image for gbrain — packages the self-contained binary built by
# scripts/build.sh. The binary is statically linked (bun build --compile),
# so the runtime image only needs CA certs and timezone data.
#
# Build: podman build -t ghcr.io/corv89/gbrain:latest -f Containerfile .

# Pinned to the digest of the :latest multi-arch index (2026-12-29).
# To bump, resolve the new digest:
#   curl -sI -H "Accept: application/vnd.oci.image.index.v1+json" \
#     https://quay.io/v2/fedora/fedora-minimal/manifests/latest | grep -i docker-content-digest
FROM quay.io/fedora/fedora-minimal:latest@sha256:f4ab353c61c58ac1a765bee4b7afa7d7ce2dc369e984108b7a57c637ce2fa124

# CA certs for HTTPS (LLM providers, Postgres over TLS) and timezone data.
RUN microdnf install -y ca-certificates tzdata && microdnf clean all

# The self-contained gbrain binary from scripts/build.sh.
COPY bin/gbrain /usr/local/bin/gbrain

# Non-root user for running the MCP server. fedora-minimal already ships
# `nobody` at UID 65534, so only create the user if the UID is still free.
RUN microdnf install -y shadow-utils && microdnf clean all && \
    (id -u 65534 >/dev/null 2>&1 || \
     useradd --system --uid 65534 --no-create-home --shell /sbin/nologin gbrain)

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
