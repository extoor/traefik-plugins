# traefik-plugins

[English](README.md) | [Українська](README.uk.md) | **Русский**

Официальный образ [Traefik](https://hub.docker.com/_/traefik) с исходниками плагинов, встроенными как
[локальные плагины](https://doc.traefik.io/traefik/plugins/), так что Traefik никогда не скачивает их с
plugins.traefik.io при запуске. Неудачная загрузка оттуда отключает все плагины на этом поде и
ломает каждый маршрут, который использует middleware с плагином.

Образ: `ghcr.io/extoor/traefik-plugins:<версия-traefik>-p<n>` (`<n>`: номер сборки для этой версии Traefik) (linux/amd64, linux/arm64),
собирается [GitHub Actions](.github/workflows/image.yml).

| Плагин | Модуль | Версия |
|---|---|---|
| crowdsec-bouncer | github.com/maxlerebourg/crowdsec-bouncer-traefik-plugin | v1.8.2 |
| geoblock | github.com/PascalMinder/geoblock | v0.3.8 |
| traefikgeoip2 | github.com/traefik-plugins/traefikgeoip2 | v0.22.0 |
| traefik-oidc-auth | github.com/sevensolutions/traefik-oidc-auth | v0.24.0 |

## Использование с Helm-чартом Traefik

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

Имя плагина в `--experimental.localPlugins.<name>` должно совпадать с ключом в `spec.plugin` Middleware.

## Обновить плагин или Traefik

1. Поменяйте тег в [plugins.txt](plugins.txt) или `TRAEFIK_VERSION` в [Dockerfile](Dockerfile).
2. Запушьте в `main`, затем поставьте тег релиза: `git tag v3.8.0-p2 && git push --tags`.
3. Укажите новый тег в values Helm и обновите релиз.
