FROM ubuntu:24.04 AS downloader

ARG FLYX_VERSION

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates curl \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /tmp/download

RUN set -eux; \
    VERSION="${FLYX_VERSION#v}"; \
    ASSET="flyx-${VERSION}-linux-x86_64-cuda13.tar.gz"; \
    URL="https://github.com/enwove/flyx/releases/download/${FLYX_VERSION}"; \
    curl -fSL --retry 3 "${URL}/${ASSET}" -o "${ASSET}"; \
    curl -fSL --retry 3 "${URL}/SHA256SUMS.txt" -o SHA256SUMS.txt; \
    awk -v asset="$ASSET" '$2 == asset || $2 == "*" asset {print; found++} END {if (found != 1) exit 1}' SHA256SUMS.txt > asset.sha256; \
    sha256sum --strict -c asset.sha256; \
    mkdir -p /opt/flyx; \
    tar -xzf "${ASSET}" -C /opt/flyx --strip-components=1

FROM ubuntu:24.04

ARG FLYX_VERSION

LABEL org.opencontainers.image.title="Flyx" \
      org.opencontainers.image.description="Unofficial container of Flyx CUDA 13 inference server" \
      org.opencontainers.image.version="${FLYX_VERSION}" \
      org.opencontainers.image.source="https://github.com/alhadebe/flyx-docker" \
      org.opencontainers.image.url="https://github.com/enwove/flyx" \
      org.opencontainers.image.licenses="Apache-2.0"

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

COPY --from=downloader /opt/flyx /opt/flyx

ENV PATH="/opt/flyx/bin:${PATH}" \
    LD_LIBRARY_PATH="/opt/flyx/lib:/opt/flyx/lib/flyx" \
    FLYX_BACKEND_DIR="/opt/flyx/lib/flyx" \
    NVIDIA_VISIBLE_DEVICES=all \
    NVIDIA_DRIVER_CAPABILITIES=compute,utility \
    HF_HOME=/cache/huggingface

WORKDIR /opt/flyx

RUN flyx --version

EXPOSE 8080

ENTRYPOINT ["/opt/flyx/bin/flyx"]

CMD ["serve", "--host", "0.0.0.0", "--port", "8080", "--no-browser", "--no-monitor"]
