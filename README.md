# traefik-plugins

**English** | [Українська](README.uk.md) | [Русский](README.ru.md)

<p>
  <a href="https://github.com/extoor/traefik-plugins/actions/workflows/image.yml?query=branch%3Amain"><img src="https://github.com/extoor/traefik-plugins/actions/workflows/image.yml/badge.svg?branch=main" alt="Image"></a>
  <a href="https://github.com/extoor/traefik-plugins/actions/workflows/scan.yml"><img src="https://github.com/extoor/traefik-plugins/actions/workflows/scan.yml/badge.svg" alt="Image scan (trivy)"></a>
  <a href="https://github.com/extoor/traefik-plugins/actions/workflows/plugins.yml"><img src="https://github.com/extoor/traefik-plugins/actions/workflows/plugins.yml/badge.svg" alt="Plugin updates"></a>
  <a href="https://github.com/extoor/traefik-plugins/tags"><img src="https://img.shields.io/github/v/tag/extoor/traefik-plugins?sort=semver&label=image" alt="Image tag"></a>
</p>

Official [Traefik](https://hub.docker.com/_/traefik) image with plugin sources baked in as
[local plugins](https://doc.traefik.io/traefik/plugins/), so Traefik never downloads them from
plugins.traefik.io at startup. A failed download there disables all plugins on that pod and
breaks every route that uses a plugin middleware.

Image: `ghcr.io/extoor/traefik-plugins:<traefik-version>-p<n>` (`<n>`: build number for that Traefik version) (linux/amd64, linux/arm64, linux/arm/v6 — also for ARMv7),
built by [GitHub Actions](.github/workflows/image.yml).

| Plugin | Module | Version |
|---|---|---|
| crowdsec-bouncer | github.com/maxlerebourg/crowdsec-bouncer-traefik-plugin | v1.8.4 |
| geoblock | github.com/PascalMinder/geoblock | v0.3.9 |
| traefikgeoip2 | github.com/traefik-plugins/traefikgeoip2 | v0.22.0 |
| traefik-oidc-auth | github.com/sevensolutions/traefik-oidc-auth | v0.25.1 |

### Own Traefik binary (temporary)

Since v3.8.2-p3 the `traefik` binary is built here from the official release source (`traefik-v3.8.2.src.tar.gz`,
pinned by checksum, web UI included) with `golang.org/x/net` raised to v0.65.0: Traefik v3.8.2 ships v0.63.0 with
CVE-2026-97044 and CVE-2026-97047 (HIGH, fixed in v0.64.0). Same version, codename and build flags as the release;
cross-compiled, no emulation. The rest of the image is the official one, with its Alpine packages upgraded at build time (since v3.8.2-p4). The stage `traefik` in the
[Dockerfile](Dockerfile) is removed as soon as a Traefik release ships the fixed module; until then a Dependabot bump
of `FROM` fails the test on purpose, so the source stage is updated (or dropped) together with it.

## Use with the Traefik Helm chart

```yaml
image:
  registry: ghcr.io
  repository: extoor/traefik-plugins
  tag: v3.8.2-p1
additionalArguments:
  - --experimental.localPlugins.crowdsec-bouncer.moduleName=github.com/maxlerebourg/crowdsec-bouncer-traefik-plugin
  - --experimental.localPlugins.geoblock.moduleName=github.com/PascalMinder/geoblock
  - --experimental.localPlugins.traefikgeoip2.moduleName=github.com/traefik-plugins/traefikgeoip2
  - --experimental.localPlugins.traefik-oidc-auth.moduleName=github.com/sevensolutions/traefik-oidc-auth
```

The plugin name in `--experimental.localPlugins.<name>` must match the key in Middleware `spec.plugin`.

## Use with Docker Compose

Static configuration (`traefik.yml`): the same plugin names under `experimental.localPlugins` (no
`experimental.plugins`: nothing is downloaded at startup, so the root file system can stay read-only).

```yaml
experimental:
  localPlugins:
    crowdsec-bouncer:
      moduleName: github.com/maxlerebourg/crowdsec-bouncer-traefik-plugin
    geoblock:
      moduleName: github.com/PascalMinder/geoblock
    traefikgeoip2:
      moduleName: github.com/traefik-plugins/traefikgeoip2
    traefik-oidc-auth:
      moduleName: github.com/sevensolutions/traefik-oidc-auth
```

```yaml
services:
  traefik:
    image: ghcr.io/extoor/traefik-plugins:v3.8.2-p1@sha256:<digest>
    read_only: true
    cap_drop: [ALL]
    cap_add: [NET_BIND_SERVICE]
    security_opt: [no-new-privileges:true]
    volumes:
      - ./traefik:/etc/traefik
```

Every build is scanned with trivy (any HIGH or CRITICAL finding fails it, nothing is pushed) and started once to
check that Traefik loads every plugin of `plugins.txt`.

## Automatic updates

- **Plugins**: every Monday [plugins.yml](.github/workflows/plugins.yml) runs `./check-plugins.sh --update`. A safe
  update (same major version; for 0.x patch releases only, since a 0.x minor release may change the settings) is
  committed to the branch `auto/plugins`, tested, fast-forwarded into `main` and released. Other updates stay as they
  are, and the `pending` job turns the run red until a person bumps [plugins.txt](plugins.txt) after reading the
  release notes.
- **Traefik and the actions**: Dependabot ([.github/dependabot.yml](.github/dependabot.yml)) opens pull requests;
  [image.yml](.github/workflows/image.yml) tests them and merges every update that is not a major one.
- **Test** ([test.yml](.github/workflows/test.yml)), before anything is published: a linux/amd64 build, trivy (any
  HIGH or CRITICAL finding fails), and Traefik started read-only with every plugin, which must log `Plugins loaded`.
- **Release**: a push to `main` that changes `Dockerfile`, `plugins.txt` or `fetch-plugins.sh` publishes the next tag
  `v<traefik>-p<n>` (image and git tag) besides `sha-…` and `latest`.
- **Scan**: [scan.yml](.github/workflows/scan.yml) scans `latest` daily with trivy (Security tab, red badge on HIGH or
  CRITICAL), so a CVE published after the build is seen without a push.

## Update by hand

1. Change the tag in [plugins.txt](plugins.txt) or the tag and digest of `FROM` in the [Dockerfile](Dockerfile).
2. Push to `main`: the next tag `v<traefik>-p<n>` is released automatically (or tag one by hand: `git tag v3.8.2-p2 && git push --tags`).
3. Set the new tag in the Helm values and upgrade.
