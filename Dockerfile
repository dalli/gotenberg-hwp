FROM golang:1.25 AS gotenberg-builder

ARG GOTENBERG_VERSION=v8.26.0

WORKDIR /src

RUN set -eux; \
    apt-get update; \
    apt-get install -y --no-install-recommends ca-certificates curl; \
    rm -rf /var/lib/apt/lists/*; \
    curl -fL --retry 3 --retry-delay 2 \
    -o /tmp/gotenberg.tar.gz \
    "https://github.com/gotenberg/gotenberg/archive/refs/tags/${GOTENBERG_VERSION}.tar.gz"; \
    tar -xzf /tmp/gotenberg.tar.gz --strip-components=1 -C /src; \
    rm -f /tmp/gotenberg.tar.gz

# Add .hwpx to LibreOffice route accepted extensions.
RUN set -eux; \
    awk '1; /".hwp",/ { print "\t\t\".hwpx\"," }' pkg/modules/libreoffice/api/api.go > /tmp/api.go; \
    mv /tmp/api.go pkg/modules/libreoffice/api/api.go; \
    grep -n '".hwpx"' pkg/modules/libreoffice/api/api.go

RUN set -eux; \
    go mod download; \
    go build -o /out/gotenberg -ldflags "-s -w -X 'github.com/gotenberg/gotenberg/v8/cmd.Version=${GOTENBERG_VERSION}'" cmd/gotenberg/main.go

FROM gotenberg/gotenberg:8

ARG H2O_VERSION=v0.7.10
ARG H2O_SHA256=06509458e7fe116b604a9e70a503f8444afa43daae2f47118629440012f7f720

USER root

COPY --from=gotenberg-builder /out/gotenberg /usr/bin/gotenberg

RUN set -eux; \
    apt-get update; \
    apt-get install -y --no-install-recommends -t trixie-backports \
    libreoffice-java-common \
    ure-java \
    default-jre-headless; \
    rm -rf /var/lib/apt/lists/*; \
    curl -fL --retry 3 --retry-delay 2 \
    -o /tmp/H2Orestart.oxt \
    "https://github.com/ebandal/H2Orestart/releases/download/${H2O_VERSION}/H2Orestart.oxt"; \
    echo "${H2O_SHA256}  /tmp/H2Orestart.oxt" | sha256sum -c -; \
    unopkg add --shared --force --suppress-license /tmp/H2Orestart.oxt; \
    unopkg list --shared | grep -i h2orestart; \
    rm -f /tmp/H2Orestart.oxt

USER gotenberg
