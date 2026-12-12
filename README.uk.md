# traefik-plugins

[English](README.md) | **Українська** | [Русский](README.ru.md)

Офіційний образ [Traefik](https://hub.docker.com/_/traefik) з вихідним кодом плагінів, вбудованим як
[локальні плагіни](https://doc.traefik.io/traefik/plugins/), тож Traefik ніколи не завантажує їх з
plugins.traefik.io під час запуску. Невдале завантаження звідти вимикає всі плагіни на цьому поді й
ламає кожен маршрут, що використовує middleware з плагіном.

Образ: `ghcr.io/extoor/traefik-plugins:<версія-traefik>-p<n>` (`<n>`: номер збірки для цієї версії Traefik) (linux/amd64, linux/arm64),
збирається [GitHub Actions](.github/workflows/image.yml).

| Плагін | Модуль | Версія |
|---|---|---|
| crowdsec-bouncer | github.com/maxlerebourg/crowdsec-bouncer-traefik-plugin | v1.8.4 |
| geoblock | github.com/PascalMinder/geoblock | v0.3.9 |
| traefikgeoip2 | github.com/traefik-plugins/traefikgeoip2 | v0.22.0 |
| traefik-oidc-auth | github.com/sevensolutions/traefik-oidc-auth | v0.25.1 |

## Використання з Helm-чартом Traefik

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

Ім'я плагіна в `--experimental.localPlugins.<name>` має збігатися з ключем у `spec.plugin` Middleware.

## Використання з Docker Compose

Статична конфігурація (`traefik.yml`): ті самі імена плагінів у `experimental.localPlugins` (без
`experimental.plugins`: під час запуску нічого не завантажується, тож коренева ФС може бути лише для читання).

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

Кожна збірка перевіряється trivy (будь-яка знахідка HIGH або CRITICAL зупиняє її, нічого не публікується) і
запускається один раз, щоб перевірити, що Traefik завантажує всі плагіни з `plugins.txt`.

## Оновити плагін або Traefik

1. Змініть тег у [plugins.txt](plugins.txt) або тег у `FROM` у [Dockerfile](Dockerfile).
2. Запуште в `main`, потім поставте тег релізу: `git tag v3.8.2-p2 && git push --tags`.
3. Вкажіть новий тег у values Helm і оновіть реліз.

Нові версії знаходяться автоматично: Dependabot ([.github/dependabot.yml](.github/dependabot.yml)) відкриває
pull request'и для базового образу Traefik і actions; щотижневий workflow `plugins` запускає
[check-plugins.sh](check-plugins.sh) і стає червоним, якщо в плагіна з `plugins.txt` вийшов новий реліз
(`./check-plugins.sh` локально робить ту саму перевірку).
