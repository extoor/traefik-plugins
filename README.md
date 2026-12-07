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
| crowdsec-bouncer | github.com/maxlerebourg/crowdsec-bouncer-traefik-plugin | v1.8.2 |
| geoblock | github.com/PascalMinder/geoblock | v0.3.8 |
| traefikgeoip2 | github.com/traefik-plugins/traefikgeoip2 | v0.22.0 |
| traefik-oidc-auth | github.com/sevensolutions/traefik-oidc-auth | v0.24.0 |

## Use with the Traefik Helm chart

```yaml
image:
  registry: ghcr.io
  repository: extoor/traefik-plugins
  tag: v3.8.0-p1
additionalArguments:
  - --experimental.localPlugins.crowdsec-bouncer.moduleName=github.com/maxlerebourg/crowdsec-bouncer-traefik-plugin
  - --experimental.localPlugins.geoblock.moduleName=github.com/PascalMinder/geoblock
  - --experimental.localPlugins.traefikgeoip2.moduleName=github.com/traefik-plugins/traefikgeoip2
  - --experimental.localPlugins.traefik-oidc-auth.moduleName=github.com/sevensolutions/traefik-oidc-auth
```

The plugin name in `--experimental.localPlugins.<name>` must match the key in Middleware `spec.plugin`.

## Update a plugin or Traefik

1. Change the tag in [plugins.txt](plugins.txt) or `TRAEFIK_VERSION` in the [Dockerfile](Dockerfile).
2. Push to `main`, then tag a release: `git tag v3.8.0-p2 && git push --tags`.
3. Set the new tag in the Helm values and upgrade.
