# Traefik with plugins baked in as local plugins, so Traefik does not download them from
# plugins.traefik.io on every start (a failed download disables all plugins on that pod).
# Plugin sources: ./fetch-plugins.sh (versions in plugins.txt). COPY only, no RUN:
# builds for any platform without emulation.
ARG TRAEFIK_VERSION=v3.8.0
FROM docker.io/library/traefik:${TRAEFIK_VERSION}
# Traefik looks for ./plugins-local relative to its working directory
WORKDIR /
COPY plugins-local /plugins-local
