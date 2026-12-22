# Traefik with plugins baked in as local plugins, so Traefik does not download them from
# plugins.traefik.io on every start (a failed download disables all plugins on that pod).
# Plugin sources: ./fetch-plugins.sh (versions in plugins.txt).
#
# Own Traefik binary (stage "traefik"): the official release source with golang.org/x/net raised past
# CVE-2026-97044 / CVE-2026-97047 (v3.8.2 ships v0.63.0, fixed in v0.64.0). Cross-compiled on the build platform,
# so every platform builds without emulation. Drop the stage and its COPY below once a Traefik release ships the
# fixed module. TRAEFIK_SRC_VERSION must match the tag of the final FROM (checked by test.yml).

# Go of the Traefik release (.go-version), literal tag + digest so Dependabot can propose updates
FROM --platform=$BUILDPLATFORM docker.io/library/golang:1.27.5-alpine@sha256:8a75a689dd0c842764e6df05ff6d8a06fd2c2824f3668352f747bef28e6b39fa AS traefik
ARG TRAEFIK_SRC_VERSION=v3.8.2
# CODENAME of the Traefik release workflow (.github/workflows/release.yaml of that tag)
ARG TRAEFIK_CODENAME=salers
ARG XNET_VERSION=v0.65.0
ARG TARGETOS
ARG TARGETARCH
ARG TARGETVARIANT
# Release source tarball (the web UI is already built in it); checksum = the asset digest GitHub shows for it
ADD --checksum=sha256:279b51c2a98afc5eb2abf25809e23b061d879ee93b74c606ea5f9bb262d9f4ad \
    https://github.com/traefik/traefik/releases/download/${TRAEFIK_SRC_VERSION}/traefik-${TRAEFIK_SRC_VERSION}.src.tar.gz /src.tar.gz
WORKDIR /src
ENV CGO_ENABLED=0 GOTOOLCHAIN=local GOFLAGS=-mod=mod
RUN tar -xzf /src.tar.gz && rm /src.tar.gz
RUN --mount=type=cache,target=/go/pkg/mod \
    go get "golang.org/x/net@${XNET_VERSION}" && go mod tidy && go mod verify
# The flags of the release build (Makefile / .goreleaser.yml.tmpl of Traefik)
RUN --mount=type=cache,target=/go/pkg/mod --mount=type=cache,target=/root/.cache/go-build \
    GOOS="$TARGETOS" GOARCH="$TARGETARCH" GOARM="${TARGETVARIANT#v}" \
    go build -trimpath -o /out/traefik -ldflags "-s -w \
      -X github.com/traefik/traefik/v3/pkg/version.Version=${TRAEFIK_SRC_VERSION} \
      -X github.com/traefik/traefik/v3/pkg/version.Codename=${TRAEFIK_CODENAME} \
      -X github.com/traefik/traefik/v3/pkg/version.BuildDate=$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
      ./cmd/traefik

# Traefik version: the tag below, pinned by digest (literal tag + digest, so Dependabot can propose updates)
FROM docker.io/library/traefik:v3.8.2@sha256:941d9c397e4e3a22376d0c7d188c441375f42ff6314330a67ab9ea5a21c32968
# Alpine packages of the base image upgraded (fixes that came out after the upstream image was built, e.g. busybox)
RUN apk upgrade --no-cache
COPY --from=traefik /out/traefik /usr/local/bin/traefik
# Traefik looks for ./plugins-local relative to its working directory
WORKDIR /
COPY plugins-local /plugins-local
