# traefik-plugins

**English** | [Українська](README.uk.md) | [Русский](README.ru.md)

Official [Traefik](https://hub.docker.com/_/traefik) image with plugin sources baked in as
[local plugins](https://doc.traefik.io/traefik/plugins/), so Traefik never downloads them from
plugins.traefik.io at startup. A failed download there disables all plugins on that pod and
breaks every route that uses a plugin middleware.

Image: `ghcr.io/extoor/traefik-plugins:<traefik-version>-p<n>` (`<n>`: build number for that Traefik version) (linux/amd64, linux/arm64),
built by [GitHub Actions](.github/workflows/image.yml).

| Plugin | Module | Version |
|---|---|---|
| crowdsec-bouncer | github.com/maxlerebourg/crowdsec-bouncer-traefik-plugin | v1.8.4 |
| geoblock | github.com/PascalMinder/geoblock | v0.3.9 |
| traefikgeoip2 | github.com/traefik-plugins/traefikgeoip2 | v0.22.0 |
| traefik-oidc-auth | github.com/sevensolutions/traefik-oidc-auth | v0.25.1 |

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

## Update a plugin or Traefik

1. Change the tag in [plugins.txt](plugins.txt) or the tag of `FROM` in the [Dockerfile](Dockerfile).
2. Push to `main`, then tag a release: `git tag v3.8.2-p2 && git push --tags`.
3. Set the new tag in the Helm values and upgrade.

New versions are found automatically: Dependabot ([.github/dependabot.yml](.github/dependabot.yml)) opens
pull requests for the Traefik base image and the actions; the weekly `plugins` workflow runs
[check-plugins.sh](check-plugins.sh) and turns red when a plugin in `plugins.txt` has a newer release
(`./check-plugins.sh` locally does the same check).
