# traefik-plugins

[English](README.md) | **Українська** | [Русский](README.ru.md)

<p>
  <a href="https://github.com/extoor/traefik-plugins/actions/workflows/image.yml?query=branch%3Amain"><img src="https://github.com/extoor/traefik-plugins/actions/workflows/image.yml/badge.svg?branch=main" alt="Image"></a>
  <a href="https://github.com/extoor/traefik-plugins/actions/workflows/scan.yml"><img src="https://github.com/extoor/traefik-plugins/actions/workflows/scan.yml/badge.svg" alt="Image scan (trivy)"></a>
  <a href="https://github.com/extoor/traefik-plugins/actions/workflows/plugins.yml"><img src="https://github.com/extoor/traefik-plugins/actions/workflows/plugins.yml/badge.svg" alt="Plugin updates"></a>
  <a href="https://github.com/extoor/traefik-plugins/tags"><img src="https://img.shields.io/github/v/tag/extoor/traefik-plugins?sort=semver&label=image" alt="Image tag"></a>
</p>

Офіційний образ [Traefik](https://hub.docker.com/_/traefik) з вихідним кодом плагінів, вбудованим як
[локальні плагіни](https://doc.traefik.io/traefik/plugins/), тож Traefik ніколи не завантажує їх з
plugins.traefik.io під час запуску. Невдале завантаження звідти вимикає всі плагіни на цьому поді й
ламає кожен маршрут, що використовує middleware з плагіном.

Образ: `ghcr.io/extoor/traefik-plugins:<версія-traefik>-p<n>` (`<n>`: номер збірки для цієї версії Traefik) (linux/amd64, linux/arm64, linux/arm/v6 — підходить і для ARMv7),
збирається [GitHub Actions](.github/workflows/image.yml).

| Плагін | Модуль | Версія |
|---|---|---|
| crowdsec-bouncer | github.com/maxlerebourg/crowdsec-bouncer-traefik-plugin | v1.8.4 |
| geoblock | github.com/PascalMinder/geoblock | v0.3.9 |
| traefikgeoip2 | github.com/traefik-plugins/traefikgeoip2 | v0.22.0 |
| traefik-oidc-auth | github.com/sevensolutions/traefik-oidc-auth | v0.25.1 |

### Власний бінарник Traefik (тимчасово)

З v3.8.2-p3 бінарник `traefik` збирається тут з офіційних сирців релізу (`traefik-v3.8.2.src.tar.gz`, закріплений за
контрольною сумою, вебінтерфейс усередині) з `golang.org/x/net`, піднятим до v0.65.0: у Traefik v3.8.2 v0.63.0 з
CVE-2026-97044 і CVE-2026-97047 (HIGH, виправлені у v0.64.0). Та сама версія, кодова назва і прапорці збирання, що й у
релізу; крос-компіляція, без емуляції. Решта образу — офіційна, пакети Alpine оновлюються під час збирання (з v3.8.2-p4). Стадія `traefik` у [Dockerfile](Dockerfile)
прибирається, щойно реліз Traefik вийде з виправленим модулем; доти оновлення `FROM` від Dependabot навмисно не
проходить тест, щоб стадія сирців оновлювалася (або прибиралася) разом із ним.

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

## Автоматичні оновлення

- **Плагіни**: щопонеділка [plugins.yml](.github/workflows/plugins.yml) запускає `./check-plugins.sh --update`.
  Безпечне оновлення (та сама мажорна версія; для 0.x лише patch-релізи, бо мінорний реліз 0.x може змінити
  налаштування) комітиться в гілку `auto/plugins`, перевіряється, переноситься в `main` (fast-forward) і
  публікується. Інші оновлення лишаються як є, а job `pending` робить запуск червоним, доки людина не оновить
  [plugins.txt](plugins.txt), прочитавши release notes.
- **Traefik і actions**: Dependabot ([.github/dependabot.yml](.github/dependabot.yml)) відкриває pull request'и;
  [image.yml](.github/workflows/image.yml) перевіряє їх і зливає кожне оновлення, крім мажорних.
- **Перевірка** ([test.yml](.github/workflows/test.yml)) перед будь-якою публікацією: збірка linux/amd64, trivy
  (будь-яка знахідка HIGH або CRITICAL — помилка) і запуск Traefik лише для читання з усіма плагінами, який має
  записати в лог `Plugins loaded`.
- **Реліз**: push у `main`, що змінює `Dockerfile`, `plugins.txt` або `fetch-plugins.sh`, публікує наступний тег
  `v<traefik>-p<n>` (образ і git-тег) поряд із `sha-…` і `latest`.
- **Сканування**: [scan.yml](.github/workflows/scan.yml) щодня перевіряє `latest` через trivy (вкладка Security,
  червоний значок при HIGH або CRITICAL), тож CVE, опубліковану після збірки, видно і без push.

## Оновити вручну

1. Змініть тег у [plugins.txt](plugins.txt) або тег і digest у `FROM` у [Dockerfile](Dockerfile).
2. Запуште в `main`: наступний тег `v<traefik>-p<n>` публікується автоматично (або поставте тег вручну: `git tag v3.8.2-p2 && git push --tags`).
3. Вкажіть новий тег у values Helm і оновіть реліз.
