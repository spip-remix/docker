# Friends of SPIP

## Build

All the images are described in [`docker-bake.hcl`](./docker-bake.hcl): one entry per PHP version
(`PHP_VERSIONS`), one entry per MariaDB or MySQL version (`MARIADB_VERSIONS`, `MYSQL_VERSIONS`), and the version of `spip/docs` (`DOCS`). Build them with [Docker Buildx Bake](https://docs.docker.com/build/bake/):

```bash
docker buildx bake --print                    # resolved configuration (JSON), nothing is built
docker buildx bake                            # maintained images (PHP 8.2+, MariaDB, MySQL) and spip/docs
docker buildx bake legacy                     # PHP 7.4 to 8.1 and MySQL 5.7, only rebuilt on demand
docker buildx bake tools-8-5 sql-12-3 docs    # some images: <role>-<version>, docs
```

The targets build for `linux/amd64` and `linux/arm64`. To test an image locally, build it for your platform only
and load it:

```bash
docker buildx bake --set "*.platform=linux/arm64" --set "*.attest=" --load tools-8-5
```

- `--set` overrides a setting of `docker-bake.hcl` for this run only (`<target>.<setting>=<value>`, `*` for all targets),
- `*.platform=linux/arm64`: your platform only. Use `linux/arm64` on Apple Silicon or another ARM machine,
  `linux/amd64` on an Intel or AMD machine. A multi-platform image cannot be loaded in Docker, and the other platform
  would be emulated (slow),
- `*.attest=`: no provenance nor SBOM, which are only useful for the published images,
- `--load`: loads the image in Docker, to run it with `docker run`.

## Automatic builds

The workflow [`.github/workflows/images.yml`](./.github/workflows/images.yml) builds each platform on a native
GitHub runner (`linux/amd64` and `linux/arm64`), then publishes both under the same tags:

- pull request: the images affected by the change are built, not published,
- merge on `main`: the affected images are published, and the changed Docker Hub overviews are updated,
- every Monday at 4:17 UTC: the maintained images and `spip/docs` are rebuilt without cache and published,
  to bring the fixes of the base images under the same tags,
- manually (**Run workflow**, from `main`): chosen targets or groups (`tools-8-5`, `legacy`…), published on demand,
  and the overviews if asked.

[`.github/scripts/targets.sh`](./.github/scripts/targets.sh) lists the affected images: the changed entries of
`docker-bake.hcl`, and the files used by each image. The legacy versions are only rebuilt when their own entry changes.

In a pull request, [`.github/scripts/check.sh`](./.github/scripts/check.sh) also checks that the tables of tags of
the Docker Hub overviews are up to date, and that a new Zensical, pymarkdown or Python in `spip/docs` comes with a new version
of the image (`DOCS.version`).

## Version updates

[Renovate](https://docs.renovatebot.com/) ([`renovate.json`](./renovate.json)) opens pull requests on weekends,
before the weekly rebuild, for:

- the PHP patches of the maintained versions, Xdebug and Composer, grouped in one pull request ("PHP images"),
- the MariaDB and MySQL patches of `spip/sql` ("spip/sql"),
- Zensical, pymarkdown and Python of `spip/docs` ("spip/docs"),
- the actions of the workflows ("GitHub Actions").

Renovate also updates the default values of the `ARG` of the Dockerfile (PHP, Composer, MariaDB, MySQL, Python) in the same pull
requests: they stay aligned with `docker-bake.hcl`. Composer comes only from the `Dockerfile` (`ARG COMPOSER`), as
`docker-bake.hcl` keeps its default for PHP 8.1+.

A new minor version of PHP or a new LTS version of MariaDB or MySQL is not proposed: it is a new entry of `docker-bake.hcl`. The pull requests are merged by
hand, since merging publishes the images. Before merging:

- "PHP images" and "spip/sql": run `docs/hub/tags.sh` and commit the updated tables,
- "spip/docs": change `DOCS.version` (the version of the image) according to the changes of Zensical, then run
  `docs/hub/tags.sh`.

The [Dependency Dashboard](https://github.com/spip-remix/docker/issues?q=is%3Aissue+%22Dependency+Dashboard%22) issue
lists the followed versions and the pending updates.

## Docker Hub overviews

The overview pages of [spip/tools](https://hub.docker.com/r/spip/tools), [spip/fpm](https://hub.docker.com/r/spip/fpm),
[spip/apache](https://hub.docker.com/r/spip/apache), [spip/sql](https://hub.docker.com/r/spip/sql) and [spip/docs](https://hub.docker.com/r/spip/docs) are kept in [`docs/hub/`](./docs/hub/).
After a change of the versions in `docker-bake.hcl`, regenerate their "Supported tags" tables with `docs/hub/tags.sh`.

## Usage

See [Versions](https://hub.docker.com/r/spip/tools/tags)

`spip/tools` provides PHP, its extensions, Composer, `make`, `jq`, `sqlite3`, `rg` (ripgrep) and `parallel-lint`.
The other QA tools (phpstan, ecs, rector, phpunit, php-cs-fixer) **come from the project**:
the Makefile runs `composer install`, then uses `vendor/bin/<tool>`, so the versions are the ones
of the project (add the tools, or `spip-league/qa-tools`, to its `require-dev`).

- `lint` lints the files listed in `phplint.lst`, or the whole project (except `vendor`, `lang`, `node_modules`, `build`)
  if there is a `composer.json`. `ecs.php` and `rector.php` are not linted, as these tools may run on a newer PHP.
- `test-coverage` uses `pcov` (not available on PHP 8.6 yet). `pcov` is disabled by default (`pcov.enabled=0`),
  the Makefile enables it only for the coverage.
- `audit` fails when Composer reports a vulnerability.
- Reports are written in `build/`: `phplint.json`, `phpstan.json` (GitLab code quality), `junit.xml`, `cobertura.xml`,
  `gl-audit.json`, `gl-outdated.json`. `ecs` and `rector` only output to the console (no GitLab format anymore).

Locally:

```bash
docker run --rm -v "$(pwd)":/build/app spip/tools:<version> # Display the commands list
```

Example `docker run --rm -v "$(pwd)":/build/app spip/tools:8.2`:

![Help display](./docs/help.png)

```bash
docker run --rm -v "$(pwd)":/build/app spip/tools:<version> <[command ...]>
```

Example `docker run --rm -v "$(pwd)":/build/app spip/tools:8.5 clean lint analyze`:

```txt
Looking for PHP syntax errors ...
0 error(s).
Looking for bugs with phpstan ...
Note: Using configuration file /build/app/phpstan.neon.dist.
```

Local Shortcut

`alias spip-tools='docker run --rm -v "$(pwd)":/build/app spip/tools'`

```bash
spip-tools clean test
```

in a `.gitlab-ci.yml`:

```yml
my-job:
    stage: my-stage
    image:
        name: spip/tools:<version>
        entrypoint:
        - "/bin/ash"
        - "-c"
    script:
        - make -f /Makefile <[command ...]>
    artifacts:
        - <build/[file ...]>
```

Custom your own image:

```Dockerfile
FROM spip/tools:<version>
ENV COMPOSER_AUTH="{\"github-oauth\": {\"github.com\": \"xxxxx\"}, \"gitlab-token\": {\"gitlab.my.org\":\"xxxxx\"}}"
RUN apk --no-cache add openssh git && \
    ssh-keyscan gitlab.my.org > /build/.ssh/known_host && \
    composer config --global gitlab-domains gitlab.my.org
```

```bash
docker run \
    --rm \
    -e SSH_AUTH_SOCK=/ssh-agent \
    -v "$(pwd)":/build/app \
    -v "$SSH_AUTH_SOCK":/ssh-agent \
    your/image:<version> <command>
```

## TODO

### V2

- deptrac
- template config files + check command
- src files hash(js turbo like)

### V3

- "spip-cli"

### Notes

Since PHP8.6, opcache is always present, pear is no more present.

The official PHP 8.6 images no longer compile `mbstring` (it was enabled through pear before): it is added with the other extensions of `docker-bake.hcl` (`exts`), in all images (tools, apache, fpm).

The official `php:8.6-cli-alpine` image is built with ZTS (`PHP_ZTS=1`), unlike PHP 8.5 and earlier (NTS).

PECL extensions of the tools image (`pcov`) are installed with [PIE](https://github.com/php/pie) (PHP 8.1+),
with `install-php-extensions` for older PHP versions. `xdebug` is only provided in the web images (apache, fpm).

### Zip

PHP7.4

- Zip version => 1.15.6
- Libzip headers version => 1.8.0

PHP8.5

- Zip version => 1.22.8
- Libzip version => 1.11.4
- BZIP2 compression => Yes
- XZ compression => Yes
- ZSTD compression => Yes
- AES-128 encryption => Yes
- AES-192 encryption => Yes
- AES-256 encryption => Yes
