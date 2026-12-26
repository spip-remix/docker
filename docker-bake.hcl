# Images of spip-remix/docker: spip/tools, spip/fpm, spip/apache (one per PHP version), spip/sql (one per MariaDB
# or MySQL version) and spip/docs.
#
# Locally:
#   docker buildx bake --print                 # resolved configuration (JSON), nothing is built
#   docker buildx bake tools-8-5 sql-12-3 docs # some images: <role>-<version>, docs
#   docker buildx bake                         # maintained images (PHP 8.2+, MariaDB, MySQL) and spip/docs
#   docker buildx bake legacy                  # PHP 7.4 to 8.1 and MySQL 5.7, only rebuilt on demand
#
# Test an image locally, for your platform only (linux/arm64 or linux/amd64):
#   docker buildx bake --set "*.platform=linux/arm64" --set "*.attest=" --load tools-8-5
#
# In CI (GitHub Actions), the same file is used by docker/bake-action.

variable "REGISTRY" {
  default = "spip"
}

# One entry per PHP version. A null value keeps the default of the Dockerfile.
#   version   minor version, used as the short tag (spip/tools:8.5)
#   php       exact PHP version: tag and base image (php:8.5.13-cli-alpine)
#   latest    also tagged latest
#   xdebug    Xdebug of the web images (fpm, apache), "0" for none
#   exts      PHP extensions, empty for the default of the Dockerfile
#   cli_exts  extensions specific to spip/tools (pcntl, pcov before PHP 8.1)
#   cli_pie   PECL extensions installed with PIE in spip/tools (PHP 8.1+)
#   composer  Composer version of spip/tools, null for the default of the Dockerfile
#   make, jq  versions of make and jq in spip/tools, null for the default of the Dockerfile
#   tools     Composer packages installed globally in spip/tools
variable "PHP_VERSIONS" {
  default = [
    # Not rebuilt anymore: kept for reference.
    {
      version = "5.6", php = "5.6.40", latest = false, xdebug = "0",
      exts = [], cli_exts = [], cli_pie = [],
      composer = "2.2.28", make = "4.2", jq = "1.6",
      tools = ["php-parallel-lint/php-parallel-lint=^1.4"],
    },
    # PHP end of life: only rebuilt on demand (group "legacy").
    {
      version = "7.4", php = "7.4.33", latest = false, xdebug = "3.1.6",
      exts = [], cli_exts = ["pcntl", "pcov"], cli_pie = [],
      composer = null, make = "4.3", jq = "1.6",
      tools = ["php-parallel-lint/php-parallel-lint=^1.4"],
    },
    {
      version = "8.0", php = "8.0.30", latest = false, xdebug = "3.3.2",
      exts = [], cli_exts = ["pcntl", "pcov"], cli_pie = [],
      composer = null, make = "4.3", jq = "1.6",
      tools = ["php-parallel-lint/php-parallel-lint=^1.4"],
    },
    {
      version = "8.1", php = "8.1.34", latest = false, xdebug = "3.4.7",
      exts = [], cli_exts = ["pcntl"], cli_pie = ["pecl/pcov"],
      composer = null, make = null, jq = null,
      tools = ["php-parallel-lint/php-parallel-lint=^1.4"],
    },
    # Maintained versions (default group).
    {
      version = "8.2", php = "8.2.37", latest = false, xdebug = "3.5.3",
      exts = ["gd", "intl", "zip", "opcache", "mysqli", "pgsql", "pdo_mysql", "pdo_pgsql"],
      cli_exts = ["pcntl"], cli_pie = ["pecl/pcov"],
      composer = null, make = null, jq = null,
      tools = ["php-parallel-lint/php-parallel-lint=^1.4"],
    },
    {
      version = "8.3", php = "8.3.38", latest = false, xdebug = "3.5.3",
      exts = ["gd", "intl", "zip", "opcache", "mysqli", "pgsql", "pdo_mysql", "pdo_pgsql"],
      cli_exts = ["pcntl"], cli_pie = ["pecl/pcov"],
      composer = null, make = null, jq = null,
      tools = ["php-parallel-lint/php-parallel-lint=^1.4"],
    },
    {
      version = "8.4", php = "8.4.29", latest = false, xdebug = "3.5.3",
      exts = ["gd", "intl", "zip", "opcache", "mysqli", "pgsql", "pdo_mysql", "pdo_pgsql"],
      cli_exts = ["pcntl"], cli_pie = ["pecl/pcov"],
      composer = null, make = null, jq = null,
      tools = ["php-parallel-lint/php-parallel-lint=^1.4"],
    },
    {
      version = "8.5", php = "8.5.14", latest = true, xdebug = "3.5.3",
      exts = ["gd", "intl", "zip", "opcache", "mysqli", "pgsql", "pdo_mysql", "pdo_pgsql"],
      cli_exts = ["pcntl"], cli_pie = ["pecl/pcov"],
      composer = null, make = null, jq = null,
      tools = ["php-parallel-lint/php-parallel-lint=^1.4"],
    },
    # ZTS build (official image), no Xdebug nor pcov yet.
    {
      version = "8.6", php = "8.6.1", latest = false, xdebug = "0",
      exts = ["gd", "intl", "mbstring", "zip", "mysqli", "pgsql", "pdo_mysql", "pdo_pgsql"],
      cli_exts = ["pcntl"], cli_pie = [],
      composer = null, make = null, jq = null,
      tools = ["php-parallel-lint/php-parallel-lint=^1.4"],
    },
  ]
}

# spip/sql: one entry per maintained LTS version of MariaDB.
#   version  minor version, used as the short tag (spip/sql:11.8)
#   mariadb  exact MariaDB version: tag and base image (mariadb:11.8.10)
#   latest   also tagged latest
variable "MARIADB_VERSIONS" {
  default = [
    { version = "10.11", mariadb = "10.11.20", latest = false },
    { version = "11.4", mariadb = "11.4.14", latest = false },
    { version = "11.8", mariadb = "11.8.10", latest = false },
    { version = "12.3", mariadb = "12.3.4", latest = true },
  ]
}

# spip/sql with the -mysql suffix: LTS versions of MySQL, and 5.7 to test old servers.
#   version    minor version, used in the short tag (spip/sql:8.4-mysql)
#   mysql      exact MySQL version: tag and base image (mysql:8.4.13)
#   platforms  platforms of the official image (no linux/arm64 for 5.7)
variable "MYSQL_VERSIONS" {
  default = [
    # End of life: only rebuilt on demand (group "legacy").
    { version = "5.7", mysql = "5.7.44", platforms = ["linux/amd64"] },
    # Maintained versions (default group).
    { version = "8.4", mysql = "8.4.13", platforms = ["linux/amd64", "linux/arm64"] },
    { version = "9.7", mysql = "9.7.4", platforms = ["linux/amd64", "linux/arm64"] },
  ]
}

# spip/docs: Zensical, pymarkdown, the scripts of the spip-docs GitLab CI component and a Makefile.
variable "DOCS" {
  default = { version = "1.2.3", zensical = "0.1.8", pymarkdown = "0.9.43", python = "3.15" }
}

# Tags of a PHP image: minor version, exact version, and latest if asked.
function "php_tags" {
  params = [role, v]
  result = concat(
    ["${REGISTRY}/${role}:${v.version}", "${REGISTRY}/${role}:${v.php}"],
    v.latest ? ["${REGISTRY}/${role}:latest"] : []
  )
}

# Tags of spip/sql for MariaDB: minor version, exact version, both also with the -mariadb suffix, and latest if asked.
# A tag without suffix is always MariaDB: another server must have its own suffix (-mysql).
function "mariadb_tags" {
  params = [v]
  result = concat(
    ["${REGISTRY}/sql:${v.version}", "${REGISTRY}/sql:${v.mariadb}"],
    ["${REGISTRY}/sql:${v.version}-mariadb", "${REGISTRY}/sql:${v.mariadb}-mariadb"],
    v.latest ? ["${REGISTRY}/sql:latest"] : []
  )
}

# Tags of spip/sql for MySQL: always with the -mysql suffix, never latest.
function "mysql_tags" {
  params = [v]
  result = ["${REGISTRY}/sql:${v.version}-mysql", "${REGISTRY}/sql:${v.mysql}-mysql"]
}

# Name of a target: tools-8-5 (a target name cannot contain a dot).
function "target_name" {
  params = [role, v]
  result = "${role}-${replace(v.version, ".", "-")}"
}

# Space separated list, or null (default of the Dockerfile) when empty.
function "join_or_null" {
  params = [list]
  result = length(list) == 0 ? null : join(" ", list)
}

group "default" {
  targets = ["maintained", "docs"]
}

group "maintained" {
  targets = concat(
    flatten([for r in ["tools", "fpm", "apache"] : [for v in PHP_VERSIONS : target_name(r, v) if contains(["8.2", "8.3", "8.4", "8.5", "8.6"], v.version)]]),
    [for v in MARIADB_VERSIONS : target_name("sql", v)],
    [for v in MYSQL_VERSIONS : "${target_name("sql", v)}-mysql" if v.version != "5.7"]
  )
}

group "legacy" {
  targets = concat(
    flatten([for r in ["tools", "fpm", "apache"] : [for v in PHP_VERSIONS : target_name(r, v) if contains(["7.4", "8.0", "8.1"], v.version)]]),
    [for v in MYSQL_VERSIONS : "${target_name("sql", v)}-mysql" if v.version == "5.7"]
  )
}

target "_common" {
  context    = "."
  platforms  = ["linux/amd64", "linux/arm64"]
  attest     = ["type=provenance,mode=min", "type=sbom"]
}

target "tools" {
  inherits   = ["_common"]
  name       = target_name("tools", v)
  matrix     = { v = PHP_VERSIONS }
  dockerfile = "Dockerfile"
  tags       = php_tags("tools", v)
  args = {
    PHP        = v.php
    COMPOSER   = v.composer
    MAKE       = v.make
    JQ         = v.jq
    EXTRA_EXTS = join_or_null(v.cli_exts)
    PIE_EXTS   = join_or_null(v.cli_pie)
    EXTS       = join_or_null(v.exts)
    TOOLS      = join(" ", v.tools)
  }
}

target "fpm" {
  inherits   = ["_common"]
  name       = target_name("fpm", v)
  matrix     = { v = PHP_VERSIONS }
  dockerfile = "Dockerfile.fpm-alpine"
  tags       = php_tags("fpm", v)
  args = {
    PHP    = v.php
    # Xdebug disabled in fpm 8.2 to 8.5 until January 2027: built in the same install-php-extensions call as
    # pgsql, it gets fortify-headers (postgresql-dev, clang) and stops PHP (SIGTRAP) when xdebug.log is set.
    # To be installed apart, with PIE.
    XDEBUG = contains(["8.2", "8.3", "8.4", "8.5"], v.version) ? "0" : v.xdebug
    EXTS   = join_or_null(v.exts)
  }
}

target "apache" {
  inherits   = ["_common"]
  name       = target_name("apache", v)
  matrix     = { v = PHP_VERSIONS }
  dockerfile = "Dockerfile.apache"
  tags       = php_tags("apache", v)
  args = {
    PHP    = v.php
    XDEBUG = v.xdebug
    EXTS   = join_or_null(v.exts)
  }
}

target "sql" {
  inherits   = ["_common"]
  name       = target_name("sql", v)
  matrix     = { v = MARIADB_VERSIONS }
  dockerfile = "Dockerfile.mariadb"
  tags       = mariadb_tags(v)
  args = {
    MARIADB = v.mariadb
  }
}

target "sql-mysql" {
  inherits   = ["_common"]
  name       = "${target_name("sql", v)}-mysql"
  matrix     = { v = MYSQL_VERSIONS }
  dockerfile = "Dockerfile.mysql"
  platforms  = v.platforms
  tags       = mysql_tags(v)
  args = {
    MYSQL = v.mysql
  }
}

target "docs" {
  inherits   = ["_common"]
  dockerfile = "Dockerfile.docs"
  tags = [
    "${REGISTRY}/docs:${DOCS.version}",
    "${REGISTRY}/docs:${regex("^[0-9]+\\.[0-9]+", DOCS.version)}",
    "${REGISTRY}/docs:${regex("^[0-9]+", DOCS.version)}",
  ]
  args = {
    VERSION    = DOCS.version
    ZENSICAL   = DOCS.zensical
    PYMARKDOWN = DOCS.pymarkdown
    PYTHON     = DOCS.python
  }
}
