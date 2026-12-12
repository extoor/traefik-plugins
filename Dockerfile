# Traefik with plugins baked in as local plugins, so Traefik does not download them from
# plugins.traefik.io on every start (a failed download disables all plugins on that pod).
# Plugin sources: ./fetch-plugins.sh (versions in plugins.txt). COPY only, no RUN:
# builds for any platform without emulation.
# Traefik version: the tag below, pinned by digest (literal tag + digest, so Dependabot can propose updates)
FROM docker.io/library/traefik:v3.8.2@sha256:72627d0bb6cf903d5bf83bc5c7ed623172b1d1abc3dd750cc00fb8f6890fe531
# Traefik looks for ./plugins-local relative to its working directory
WORKDIR /
COPY plugins-local /plugins-local
