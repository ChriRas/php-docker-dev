# php-docker-dev – PHP development environment from a menu

A script asks what you need and creates a ready-to-use Docker environment:
framework, PHP version, database, Xdebug, extra services. Optionally it installs the framework right away.

```bash
./setup
```

| Choice | Options |
|---|---|
| Stack | PHP console (Symfony Console + PHPUnit + PHPStan) · Symfony (**7.4 LTS** / 8) · Laravel · CakePHP 5 · TYPO3 14 LTS · Magento Open Source 2.4 · environment only, for an existing project |
| PHP | **8.6** · 8.5 · 8.4 (Magento: **8.5** · 8.4) – always with Composer 2 in the container |
| Database | MariaDB (**12.3** / 11.8 / 11.4 LTS) · MySQL (**9.7** / 8.4 LTS) · PostgreSQL (**19** / 18 / 17) · SQLite (a real database in one file) · none (no database at all; not for TYPO3 and Magento) |
| Debugger | with or without Xdebug – can be switched at any time later |
| Services | Mailpit · Redis (Magento gets OpenSearch automatically) |
| Web server | nginx 1.30 (stable) |

**Bold** = preselected. The rule: always the newest version, and where a product has LTS releases, the newest LTS. So MariaDB 12.3 LTS instead of the 13.x rolling release, MySQL 9.7 LTS instead of the Innovation releases (26.x), Symfony 7.4 LTS instead of 8.2, TYPO3 14 LTS. PHP and PostgreSQL have no LTS – there the newest is preselected (on PHP 8.6, Xdebug and Redis exist only as pre-releases, see below).

The script finds free ports by itself (8080, 8081, …), so several projects can run side by side.

---

## Requirements

- Docker with Compose v2 (Docker Desktop, OrbStack, Docker Engine on Linux)
- Bash – on macOS the bundled Bash 3.2 is enough, on Windows Git Bash or WSL2
- nothing else: PHP, Composer and the database clients run in the containers

---

## Usage

### Interactive

```bash
./setup
```

```
Which stack?
  1) PHP console (Symfony Console, PHPUnit, PHPStan) – data transformation, import/export
  2) Symfony (skeleton, Doctrine, Maker, test pack)
  3) Laravel
  4) CakePHP 5
  5) TYPO3 14 LTS
  6) Magento Open Source 2.4 (with OpenSearch)
  7) Environment only – add to an existing project
Choice [1]: 4

PHP version?
  1) PHP 8.6 (newest – Xdebug and Redis only as pre-releases)
  2) PHP 8.5
  3) PHP 8.4 (most widely supported)
Choice [1]:
…
```

At the end you get a summary, then the script builds the image, starts the containers and installs the framework.

### Without prompts

Every question can be answered with an option (`./setup --help` lists them all). With `-y` every question without an option gets its preselected answer:

```bash
./setup --stack cakephp --dir ~/projects/shop -y
```

That is CakePHP on PHP 8.6 with MariaDB 12.3, without Xdebug, Mailpit and Redis. Fully spelled out:

```bash
./setup --stack cakephp --php 8.4 --db mariadb --xdebug no --mail no --redis no --dir ~/projects/shop -y
```

```bash
./setup --stack symfony --fw-version 8 --db postgres --dir ~/projects/api -y
```

```bash
./setup --stack existing --db postgres --docroot public --xdebug yes --mail no --redis no --dir ~/projects/legacy -y
```

`--no-install` only creates and starts the environment, without `composer create-project`.

---

## What ends up in the project

```
my-project/
├── dc                          shortcuts (./dc help) – only the framework CLI of this stack
├── .gitignore                  + docker/.env, .data/
└── docker/
    ├── .env                    choices, ports, UID/GID – machine-specific, do not commit
    ├── php.env                 environment in the PHP container (DATABASE_URL, DB_*, MAILER_DSN, …)
    ├── compose.yaml            base file: php + web (nginx)
    ├── compose.mariadb.yaml    database building block (depending on the choice)
    ├── compose.mailpit.yaml    service building blocks (depending on the choice)
    ├── php/Dockerfile          multi-stage image (see below)
    ├── php/php.ini, xdebug.ini
    ├── nginx/default.conf.template
    └── db-init/                SQL run on the first database start (creates app_test)
```

`./dc` loads `docker/compose.yaml` and every `docker/compose.*.yaml` next to it. To add a service later, copy the file from `docker/services/` of this repository into the project as `docker/compose.<name>.yaml` and run `./dc start`.

Why `docker/` and not the project root? Symfony, Laravel and CakePHP keep their own `.env` files there, which Compose would otherwise read for its variables.

---

## The image: multi-stage, only what is needed

```
php:<PHP_VERSION>-fpm
  └─ base            intl, zip, opcache, mbstring, git, unzip, Composer 2
      └─ db-<driver>    mysql: pdo_mysql, mysqli · pgsql: pdo_pgsql, pgsql · sqlite: sqlite3 CLI · none
          └─ fw-<stack>    symfony: pcntl · laravel: pcntl, bcmath · typo3: gd, exif, GraphicsMagick
              │            magento: bcmath, gd, soap, sockets, xsl, ftp, memory_limit 2G · php/cakephp: –
              └─ app          EXTRA_EXTENSIONS (e.g. redis), php.ini, UID/GID mapping
                  ├─ dev         without Xdebug
                  └─ debug       with Xdebug
```

The stages are selected via `DB_DRIVER`, `FRAMEWORK` and `PHP_TARGET` from `docker/.env`. BuildKit only builds the selected path, so a CakePHP project with MariaDB gets neither pdo_pgsql nor GraphicsMagick nor Xdebug. Anything you need later goes into `docker/.env`, followed by `./dc start`:

```bash
EXTRA_EXTENSIONS="redis apcu pcov"
```

The first build takes a few minutes depending on the stack and your connection (intl, gd etc. are compiled). After that almost everything comes from the cache.

---

## Shortcuts

| Command | Purpose |
|---|---|
| `./dc start` · `./dc stop` | build + start · stop |
| `./dc info` | versions, addresses, credentials |
| `./dc sh` · `./dc root` | shell in the PHP container (as project user · as root) |
| `./dc composer …` · `./dc php …` | Composer · PHP |
| `./dc console …` · `./dc artisan …` · `./dc cake …` · `./dc typo3 …` · `./dc magento …` | framework CLI – only the one matching the stack (see below) |
| `./dc test` · `./dc stan` | PHPUnit · PHPStan |
| `./dc db` · `./dc rootdb` | database console (mariadb / mysql / psql / sqlite3 – matching the choice) |
| `./dc import dump.sql[.gz]` · `./dc export [file]` | import / export a dump |
| `./dc slowlog` | queries over 0.5 s (MariaDB, MySQL, PostgreSQL) |
| `./dc xdebug on` · `off` · `coverage` · `profile` | switch Xdebug |
| `./dc logs [service]` · `./dc url` | follow logs · address |
| `./dc down -v` | remove everything, including the database |

Everything else goes to `docker compose` unchanged (`./dc ps`, `./dc exec db bash`, …).

Each project's `./dc` only contains the framework shortcut of its own stack. A TYPO3 project gets `./dc typo3`, but no `artisan`, `cake`, `console` or `magento`:

| Stack | framework shortcut |
|---|---|
| PHP console, Symfony | `./dc console` |
| Laravel | `./dc artisan` |
| CakePHP | `./dc cake` |
| TYPO3 | `./dc typo3` |
| Magento | `./dc magento` |
| Environment only (`existing`) | detected from the project: `bin/console`, `artisan`, `bin/cake`, `bin/magento`, `typo3/cms-core` in `composer.json` – none if nothing matches |

The general shortcuts (`php`, `composer`, `test`, `stan`, `db`, `xdebug`, …) are always there. In the template `dc` of this repository the framework lines are tagged `#@<command>`; `setup` drops the ones for other stacks and removes the tag. To add a shortcut later, copy its line from the template into the project's `dc` (without the tag).

---

## Database

| | inside the containers | from your machine (PhpStorm, TablePlus) |
|---|---|---|
| MariaDB / MySQL | host `db`, port 3306 | `localhost:3307` (or the next free one) |
| PostgreSQL | host `db`, port 5432 | `localhost:5433` (or the next free one) |
| SQLite | `/var/www/html/.data/app.sqlite` | `.data/app.sqlite` in the project |

User/password/database `app`/`app`/`app`, test database `app_test`. MariaDB/MySQL additionally `root`/`root`; with PostgreSQL `app` itself is the superuser.

**SQLite or none?** SQLite is a full database: there is no extra container, but the PHP container gets the `sqlite3` client, `DATABASE_URL` points to `.data/app.sqlite` (tests: `.data/app_test.sqlite`), and `./dc db`, `import` and `export` work. **None** really means no database: no container, no driver beyond what the official PHP image already contains (`pdo_sqlite` is always built in), no `DATABASE_URL`, and `./dc db` reports that there is none.

| Stack | none means |
|---|---|
| PHP console, Symfony, existing | no database, nothing else changes (Symfony without `orm-pack`) |
| Laravel | sessions and cache in files, queues synchronous (`SESSION_DRIVER=file`, `CACHE_STORE=file`, `QUEUE_CONNECTION=sync`); the `database/database.sqlite` that Laravel's install script creates is removed again. `artisan about` still names `sqlite` as the configured default connection – it is just not used. |
| CakePHP | the start page shows "NOT able to connect to the database" – expected; DebugKit's SQL panel is switched off in `config/bootstrap.php`, otherwise every page is HTTP 500 |
| TYPO3, Magento | not offered – both cannot run without a database (Magento only supports MariaDB/MySQL) |

The frameworks find the database without any configuration of their own, because real environment variables take precedence over their `.env` files:

| Framework | reads |
|---|---|
| Symfony | `DATABASE_URL` (with `serverVersion` and `charset` – DoctrineBundle 3 requires them). In test mode Symfony appends `_test`. |
| CakePHP | `DATABASE_URL`, tests `DATABASE_TEST_URL` (via `config/app_local.php`) |
| Laravel | `DB_CONNECTION`, `DB_HOST`, `DB_DATABASE`, … |
| TYPO3, Magento | written into their configuration during setup |

If you change `DB_VERSION` in `docker/.env`, also adjust `serverVersion` in `docker/php.env`. And note: switching the major version needs a fresh volume (`./dc down -v`).

---

## Xdebug

- "With Xdebug" chosen during setup → image target `debug`, `XDEBUG_MODE=debug`
- `./dc xdebug on` / `off` changes `docker/.env` and rebuilds. The image with or without Xdebug comes from the cache, which takes seconds.
- Settings: port 9003, `client_host=host.docker.internal`, `start_with_request=yes`. Messages like "Could not connect to debugging client" are switched off, so CLI commands stay quiet when the IDE is not listening.
- **PhpStorm:** Settings → PHP → Servers: name = `PROJECT_NAME` from `docker/.env` (passed via `PHP_IDE_CONFIG`), host `localhost`, port = `WEB_PORT`, path mapping project directory → `/var/www/html`. Then "Start Listening for PHP Debug Connections".

---

## Stacks in detail

| Stack | What `./setup` does | Docroot | next |
|---|---|---|---|
| PHP console | template `templates/php-console` (Symfony Console, PHPUnit, PHPStan level 8), `composer install`, tests | `public` | `./dc composer check` |
| Symfony | `symfony/skeleton` 7.4 LTS or 8 (`--fw-version`), Flex Docker recipes off, `orm-pack` (with a DB), `maker-bundle`, `test-pack`, `phpstan` | `public` | `./dc console make:entity` |
| Laravel | `laravel/laravel` (migrates into the chosen DB right away) | `public` | `./dc artisan migrate` |
| CakePHP | `cakephp/app:^5` | `webroot` | `./dc cake bake …` |
| TYPO3 | `typo3/cms-base-distribution:^14`, unattended `typo3 setup`, creates a site | `public` | backend `/typo3`, admin / `Admin-1234` |
| Magento | `magento/project-community-edition` via the [Mage-OS mirror](https://mirror.mage-os.org/) (no keys) or repo.magento.com (with keys), `setup:install` with OpenSearch, 2FA off, developer mode | `pub` | admin `/admin`, admin / `Admin-1234` |
| Environment only (`existing`) | puts `docker/` + `dc` into an existing directory, `composer install` if there is a `composer.json` | asks | – |

The credentials `admin` / `Admin-1234` are meant for local environments only.

### Adding your own stack

Create a file `stacks/<name>.sh` with `STACK_TITLE`, `STACK_DOCROOT`, `STACK_DBS`, `STACK_PHPS`, `STACK_SERVICES`, `STACK_NGINX`, `STACK_DC` (framework shortcut in `./dc`, must match a `#@<command>` tag in `dc`) and the functions `stack_env`, `stack_install`, `stack_next` (model: `stacks/cakephp.sh`), add the name to `STACKS` at the top of `setup` and, if needed, a stage `fw-<name>` in the Dockerfile. `create_project <package>` runs `composer create-project` into the non-empty project directory.

---

## Good to know (as of December 2026)

| Topic | Background | Solution here |
|---|---|---|
| PHP 8.6 without `mbstring` | The official image `php:8.6-fpm` no longer ships mbstring (8.4/8.5 still do) | `base` always installs it; on 8.4/8.5 this does nothing |
| Xdebug for PHP 8.6 | Xdebug 3.5.3 (pecl) ends at PHP 8.5.99 | fallback to `xdebug/xdebug@master` (3.6.0alpha2-dev) |
| Redis for PHP 8.6 | phpredis 6.3.0 does not compile against 8.6 | fallback to the beta (6.4.0RC); otherwise Laravel uses `predis/predis` |
| Optional extension missing | pecl.php.net blocked or no matching version | the build still succeeds, `./setup` reports at the end what is missing |
| Doctrine: "Invalid platform version" | DoctrineBundle 3 wants `serverVersion`/`charset` in the URL | set in `docker/php.env` |
| TYPO3: "trusted hosts pattern" | host `localhost:8080` does not match nginx's `SERVER_NAME` | `config/system/additional.php` allows any host locally |
| php-fpm does not start as root | host user is root (UID 0) | setup then uses UID/GID 1000 |
| Files belong to root | container user ≠ host user | `UID`/`GID` from `id -u`/`id -g`, `usermod -o` (macOS: GID 20) |
| nginx starts before PHP | upstream `php` cannot be resolved yet | `resolver 127.0.0.11` + variable, `restart: unless-stopped` |

Composer cache: all projects share the volume `php-docker-dev-composer-cache`, so packages are downloaded only once. It is mounted as `external`, so `./dc down -v` leaves it alone. To delete it: `docker volume rm php-docker-dev-composer-cache`.

---

Magento via the mirror: Composer prints "Higher matching version … found in public repository packagist.org" twice (`magento-composer-installer`, Functional Testing Framework). That is a Composer notice, not an error. Composer correctly takes the version from the mirror.

---

## Tested

On 2026-12-07 on macOS (Apple Silicon, Docker Desktop 29.10, Compose 5.8), `setup` with the macOS Bash 3.2, Composer 2.11.3 in the image.

| Stack | PHP | Database | Extras | Result |
|---|---|---|---|---|
| PHP console | 8.4 | SQLite | – | 3 tests green, `./dc db` (sqlite3) · Xdebug switched on/off/coverage |
| Symfony 8.2 | 8.5 | PostgreSQL 18 | Xdebug, Mailpit, Redis | welcome page, Doctrine against `app` and `app_test`, Mailpit 200, Redis PONG |
| Symfony 8.2 | 8.4 | MariaDB 12.3 | – | Doctrine against `app` and `app_test`, `make:entity` |
| Laravel 13.45 | 8.6 | MySQL 8.4 | Mailpit, Redis | start page, migrations, `artisan test` green |
| Laravel 13.45 | 8.6 | MySQL 9.7 | Xdebug, Redis | Xdebug 3.6.0alpha2-dev and phpredis 6.4.0RC3 via the fallbacks; cache via Redis |
| CakePHP 5.4.5 | 8.4 | MariaDB 12.3 | – | "able to connect to the database", bake + migration, 9 tests green |
| CakePHP 5.4.5 | 8.5 | SQLite | – | same, test database as a separate file |
| TYPO3 14.3.12 | 8.4 | MariaDB 12.3 | – | frontend "Home" 200, backend login page 200 |
| TYPO3 14.3.12 | 8.5 | PostgreSQL 18 | – | same, backend user `admin` created |
| Magento 2.4.9 (mirror) | 8.4 | MariaDB 12.3 | OpenSearch 3 | start page 200, `/admin` 200, search engine opensearch, ~5 min |
| Environment only (interactive) | 8.4 | PostgreSQL 18 | Mailpit | menus via input, `composer install`, page reads the DB |
| `--no-install` | 8.5 | PostgreSQL 19 + 17, MariaDB 11.8 + 11.4 | – | DB reachable, `app_test` created |
| `./dc export` / `import` (.gz) | 8.4 | MariaDB, PostgreSQL | – | round trip, data complete |

After the translation to English (same day) these runs were repeated: PHP console with SQLite (3 tests green, Xdebug on/off), environment only interactively with PostgreSQL 18 + Mailpit (page reads `DATABASE_URL`, `app_test` created), Magento 2.4.9 with MariaDB (start page and `/admin` 200, locale `en_US`). The other stacks only had their texts changed and were not rerun.

Newest-first defaults (2026-12-08): interactive Symfony run with Enter everywhere → Symfony 7.4.25 LTS on PHP 8.6.0 with MariaDB 12.3, `dbal:run-sql` reaches the database. `--stack laravel -y` → PHP 8.6, MariaDB 12.3, no Xdebug. `--stack existing --db mysql -y` → MySQL 9.7.4 running, PHP 8.6.0. `--stack magento -y` → PHP 8.5.

No database (2026-12-08): Laravel 13 – start page 200, drivers file/file/sync, no `database.sqlite`, `artisan test` green, `./dc db` reports no database. CakePHP 5 – start page 200 with the database notice, `bake command` works, tests green; without the DebugKit change the page was HTTP 500 (MySQL driver missing).

Stack-specific `./dc` (also 2026-12-07): template filtered for every shortcut, every generated `dc` passes `sh -n`, no tags left. TYPO3 14.3.12 with SQLite: `./dc help` lists only `typo3`, `./dc typo3 --version` works, `./dc artisan` goes to `docker compose` and is rejected there. `existing` with `--no-install`: TYPO3 `composer.json` → `typo3`, a file `artisan` → `artisan`, empty directory → no framework shortcut.

Checked in the image: with SQLite, pdo_mysql/pdo_pgsql are missing, with MariaDB pdo_pgsql/gd. Magento gets bcmath, ftp, gd, soap, sockets, xsl and a 2G `memory_limit`, the other stacks 512M.

**Not tested:** Linux and Windows hosts (WSL2), Intel Macs, Magento via repo.magento.com with your own keys, Magento on PHP 8.5 or with MySQL, logging into the TYPO3 and Magento backends in a browser, an Xdebug session with PhpStorm.

---

## License

MIT – see [LICENSE](LICENSE).
