# traefik-plugins

[English](README.md) | [Українська](README.uk.md) | **Русский**

<p>
  <a href="https://github.com/extoor/traefik-plugins/actions/workflows/image.yml?query=branch%3Amain"><img src="https://github.com/extoor/traefik-plugins/actions/workflows/image.yml/badge.svg?branch=main" alt="Image"></a>
  <a href="https://github.com/extoor/traefik-plugins/actions/workflows/scan.yml"><img src="https://github.com/extoor/traefik-plugins/actions/workflows/scan.yml/badge.svg" alt="Image scan (trivy)"></a>
  <a href="https://github.com/extoor/traefik-plugins/actions/workflows/plugins.yml"><img src="https://github.com/extoor/traefik-plugins/actions/workflows/plugins.yml/badge.svg" alt="Plugin updates"></a>
  <a href="https://github.com/extoor/traefik-plugins/tags"><img src="https://img.shields.io/github/v/tag/extoor/traefik-plugins?sort=semver&label=image" alt="Image tag"></a>
</p>

Официальный образ [Traefik](https://hub.docker.com/_/traefik) с исходниками плагинов, встроенными как
[локальные плагины](https://doc.traefik.io/traefik/plugins/), так что Traefik никогда не скачивает их с
plugins.traefik.io при запуске. Неудачная загрузка оттуда отключает все плагины на этом поде и
ломает каждый маршрут, который использует middleware с плагином.

Образ: `ghcr.io/extoor/traefik-plugins:<версия-traefik>-p<n>` (`<n>`: номер сборки для этой версии Traefik) (linux/amd64, linux/arm64, linux/arm/v6 — подходит и для ARMv7),
собирается [GitHub Actions](.github/workflows/image.yml).

| Плагин | Модуль | Версия |
|---|---|---|
| crowdsec-bouncer | github.com/maxlerebourg/crowdsec-bouncer-traefik-plugin | v1.8.4 |
| geoblock | github.com/PascalMinder/geoblock | v0.3.9 |
| traefikgeoip2 | github.com/traefik-plugins/traefikgeoip2 | v0.22.0 |
| traefik-oidc-auth | github.com/sevensolutions/traefik-oidc-auth | v0.25.1 |

### Свой бинарник Traefik (временно)

С v3.8.2-p3 бинарник `traefik` собирается здесь из официальных исходников релиза (`traefik-v3.8.2.src.tar.gz`,
закреплён по контрольной сумме, веб-интерфейс внутри) с `golang.org/x/net`, поднятым до v0.65.0: в Traefik v3.8.2
v0.63.0 с CVE-2026-97044 и CVE-2026-97047 (HIGH, исправлены в v0.64.0). Та же версия, кодовое имя и флаги сборки, что
у релиза; кросс-компиляция, без эмуляции. Остальной образ — официальный, пакеты Alpine обновляются при сборке (с v3.8.2-p4). Стадия `traefik` в [Dockerfile](Dockerfile)
убирается, как только релиз Traefik выйдет с исправленным модулем; до тех пор обновление `FROM` от Dependabot нарочно
не проходит тест, чтобы стадия исходников обновлялась (или убиралась) вместе с ним.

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

## Автоматические обновления

- **Плагины**: по понедельникам [plugins.yml](.github/workflows/plugins.yml) запускает `./check-plugins.sh --update`.
  Безопасное обновление (та же мажорная версия; для 0.x только patch-релизы, потому что минорный релиз 0.x может
  поменять настройки) коммитится в ветку `auto/plugins`, проверяется, переносится в `main` (fast-forward) и
  публикуется. Остальные обновления остаются как есть, а job `pending` делает запуск красным, пока человек не
  обновит [plugins.txt](plugins.txt), прочитав release notes.
- **Traefik и actions**: Dependabot ([.github/dependabot.yml](.github/dependabot.yml)) открывает pull request'ы;
  [image.yml](.github/workflows/image.yml) проверяет их и сливает каждое обновление, кроме мажорных.
- **Проверка** ([test.yml](.github/workflows/test.yml)) перед любой публикацией: сборка linux/amd64, trivy (любая
  находка HIGH или CRITICAL — ошибка) и запуск Traefik только для чтения со всеми плагинами, который должен записать
  в лог `Plugins loaded`.
- **Релиз**: push в `main`, меняющий `Dockerfile`, `plugins.txt` или `fetch-plugins.sh`, публикует следующий тег
  `v<traefik>-p<n>` (образ и git-тег) рядом с `sha-…` и `latest`.
- **Сканирование**: [scan.yml](.github/workflows/scan.yml) каждый день проверяет `latest` через trivy (вкладка
  Security, красный значок при HIGH или CRITICAL), так что CVE, опубликованная после сборки, видна и без push.

## Обновить вручную

1. Поменяйте тег в [plugins.txt](plugins.txt) или тег и digest в `FROM` в [Dockerfile](Dockerfile).
2. Запушьте в `main`: следующий тег `v<traefik>-p<n>` публикуется автоматически (или поставьте тег вручную: `git tag v3.8.2-p2 && git push --tags`).
3. Укажите новый тег в values Helm и обновите релиз.
