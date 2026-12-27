# Changelog

All notable changes of the images built from this repository are documented in this file,
following [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

- **spip/docs** has its own version ([SemVer](https://semver.org/)), which is its tag on Docker Hub,
- **PHP images** (`spip/tools`, `spip/fpm`, `spip/apache`) follow the PHP versions: their entries are dated.
  The patches of PHP, Xdebug, Composer and PIE proposed by Renovate are not listed: see the "Supported tags"
  tables of the Docker Hub overviews,
- **spip/sql** follows the MariaDB and MySQL versions, in the same way.

## Unreleased

### spip/sql

#### Added

- New image: MariaDB (LTS versions `10.11`, `11.4`, `11.8` and `12.3`) for development and CI, with a database and
  a user `spip`, `utf8mb4` by default, and a health check. Each tag also exists with the `-mariadb` suffix (`12.3-mariadb`).
- MySQL, with the `-mysql` suffix: LTS versions `8.4-mysql` and `9.7-mysql`, and `5.7-mysql` (`linux/amd64` only,
  rebuilt on demand).

### spip/fpm

#### Removed

- Xdebug in `8.2` to `8.5`, until January 2027: built with the other extensions, it stopped PHP (SIGTRAP)
  when `xdebug.log` is set, and failed the weekly rebuild. `spip/apache` keeps it.

### spip/tools

#### Added

- `sqlite3` command, to create and fill SQLite databases in CI jobs (integration tests of a SPIP site)
  ([#212](https://github.com/spip-remix/docker/issues/212)).

#### Changed

- PIE has a fixed version (`ARG PIE`), followed by Renovate with the other PHP images updates, instead of the moving `bin` tag.
- `clean` removes only the reports written by the Makefile (`build/*.json`, `build/*.xml`) and the PHPUnit cache
  (`.phpunit.cache` or `build/.phpunit.cache`), then `build/` if it is empty, instead of the whole `build/`
  directory, which may hold other things (built site, git worktrees…).

## spip/docs

### 1.3.0 - 2026-12-27

#### Added

- `spip-docs-assemble`: several Zensical configurations in one branch (`SPIP_DOCS_CONFIGS`), each one published in
  its subdirectory, with its own versions; `<branch>:<version>` in `SPIP_DOCS_VERSIONS`, to publish a branch under
  another name; version aliases (`SPIP_DOCS_ALIASES`)
  ([spip-league/gitlab-ci#13](https://git.spip.net/spip-league/gitlab-ci/-/issues/13)).

### 1.2.4 - 2026-12-26

#### Changed

- Zensical 0.1.8 ([#225](https://github.com/spip-remix/docker/pull/225)).

### 1.2.3 - 2026-12-19

#### Changed

- Zensical 0.1.7 and pymarkdown 0.9.43 ([#216](https://github.com/spip-remix/docker/pull/216)).

### 1.2.2 - 2026-12-12

#### Changed

- Zensical 0.1.6 ([#214](https://github.com/spip-remix/docker/pull/214)).

### 1.2.1 - 2026-12-06

#### Changed

- Zensical 0.1.5 ([#208](https://github.com/spip-remix/docker/pull/208)).

### 1.2.0 - 2026-12-06

#### Fixed

- In a multi-version site, a change in the documentation of a maintenance branch is published with the
  build of this change, not with the one of the previous pipeline of the branch
  ([spip-league/gitlab-ci#16](https://git.spip.net/spip-league/gitlab-ci/-/work_items/16)):
  - `spip-docs-publish` passes the branch and the id of its `docs:version` job to the triggered pipeline
    (`SPIP_DOCS_VERSION_REF`, `SPIP_DOCS_VERSION_JOB_ID`), when the component gives this id
    (`SPIP_DOCS_VERSION_JOB_ID`, from the dotenv report of `docs:version`),
  - `spip-docs-assemble` downloads the artifact of this job for this branch, and the one of the last
    successful pipeline for the other branches, or when this artifact cannot be downloaded,
  - without these variables, nothing changes.

### 1.1.0 - 2026-12-01

#### Added

- Makefile for local use (`/Makefile`): `help` (default), `build`, `serve`, `clean`, `lint`, `lint-fix`,
  variables `CONFIG`, `DOCS`, `SITE` and `PORT` ([#201](https://github.com/spip-remix/docker/issues/201)),
- pymarkdown 0.9.42, with a default configuration when the project has no `.pymarkdown.json`,
- `make` in the image.

#### Changed

- Entry point: a target of the Makefile, otherwise a command of the image. `spip/docs:1 zensical build --strict`
  works as in 1.0.0, and the `spip-docs` GitLab CI component is not affected (`entrypoint: [""]`),
- without argument, the image outputs the list of the targets instead of the version of Zensical.

### 1.0.0 - 2026-12-01

#### Added

- Zensical 0.1.4 on Python 3.15 (Debian slim image),
- scripts of the `spip-docs` GitLab CI component: `spip-docs-check-head`, `spip-docs-assemble`,
  `spip-docs-publish` ([#193](https://github.com/spip-remix/docker/issues/193)).

## PHP images and repository

### 2026-12-01

#### Added

- Automatic builds with GitHub Actions: each platform on a native runner, published under the same tags
  on merge, every Monday or manually, built without publication in pull requests
  ([#195](https://github.com/spip-remix/docker/issues/195)),
- Docker Hub overviews updated from `docs/hub/*.md` on merge,
- version updates with Renovate ([#199](https://github.com/spip-remix/docker/issues/199)),
- checks in pull requests: tables of tags up to date, new version of `spip/docs` when its tools change.

#### Changed

- All the images are described in `docker-bake.hcl` (Docker Buildx Bake), which replaces `build.sh`,
  `docs-build.sh` and `versions.json`,
- the images are rebuilt every Monday, to bring the fixes of the base images under the same tags.

#### Fixed

- Quotes around `$(pwd)` and `$SSH_AUTH_SOCK` in the `docker run` examples.

### Before 2026-12-01

See the [history of the repository](https://github.com/spip-remix/docker/commits/main/).
