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
| crowdsec-bouncer | github.com/maxlerebourg/crowdsec-bouncer-traefik-plugin | v1.8.4 |
| geoblock | github.com/PascalMinder/geoblock | v0.3.9 |
| traefikgeoip2 | github.com/traefik-plugins/traefikgeoip2 | v0.22.0 |
| traefik-oidc-auth | github.com/sevensolutions/traefik-oidc-auth | v0.25.1 |

## Использование с Helm-чартом Traefik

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

Имя плагина в `--experimental.localPlugins.<name>` должно совпадать с ключом в `spec.plugin` Middleware.

## Использование с Docker Compose

Статическая конфигурация (`traefik.yml`): те же имена плагинов в `experimental.localPlugins` (без
`experimental.plugins`: при запуске ничего не скачивается, поэтому корневая ФС может быть только для чтения).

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

Каждая сборка проверяется trivy (любая находка HIGH или CRITICAL останавливает её, ничего не публикуется) и
запускается один раз, чтобы проверить, что Traefik загружает все плагины из `plugins.txt`.

## Обновить плагин или Traefik

1. Поменяйте тег в [plugins.txt](plugins.txt) или тег в `FROM` в [Dockerfile](Dockerfile).
2. Запушьте в `main`, затем поставьте тег релиза: `git tag v3.8.2-p2 && git push --tags`.
3. Укажите новый тег в values Helm и обновите релиз.

Новые версии находятся автоматически: Dependabot ([.github/dependabot.yml](.github/dependabot.yml)) открывает
pull request'ы для базового образа Traefik и actions; еженедельный workflow `plugins` запускает
[check-plugins.sh](check-plugins.sh) и становится красным, если у плагина из `plugins.txt` вышел новый релиз
(`./check-plugins.sh` локально делает ту же проверку).
