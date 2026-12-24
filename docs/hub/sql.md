# spip/sql

MariaDB or MySQL server for SPIP **development and CI**, with a database and a user ready for SPIP.

Source, issues and build scripts: [github.com/spip-remix/docker](https://github.com/spip-remix/docker)

## Supported tags

<!-- tags:start -->
| Tags | Server | Notes |
|---|---|---|
| `12.3`, `12.3.4`, `12.3-mariadb`, `12.3.4-mariadb`, `latest` | MariaDB 12.3.4 | LTS, default tag |
| `11.8`, `11.8.10`, `11.8-mariadb`, `11.8.10-mariadb` | MariaDB 11.8.10 | LTS |
| `11.4`, `11.4.14`, `11.4-mariadb`, `11.4.14-mariadb` | MariaDB 11.4.14 | LTS |
| `10.11`, `10.11.20`, `10.11-mariadb`, `10.11.20-mariadb` | MariaDB 10.11.20 | LTS |
| `9.7-mysql`, `9.7.4-mysql` | MySQL 9.7.4 | LTS |
| `8.4-mysql`, `8.4.13-mysql` | MySQL 8.4.13 | LTS |
<!-- tags:end -->

A tag without suffix is always MariaDB: `12.3` and `12.3-mariadb` are the same image. MySQL always has the `-mysql`
suffix.

`5.7-mysql` (end of life) is only rebuilt occasionally, to test SPIP on old servers. It only exists for `linux/amd64`:
on an ARM machine, add `--platform linux/amd64` (`platform: linux/amd64` in Compose).

For other versions, use the official images (`mariadb`, `mysql`).

## What's inside

- the official image of [MariaDB](https://hub.docker.com/_/mariadb) or [MySQL](https://hub.docker.com/_/mysql), with all its options
- a database `spip`, and a user `spip` (password `spip`) with rights on this database only
- `utf8mb4` character set and `utf8mb4_unicode_ci` collation by default, in all versions
- a health check, which succeeds once the database and the user are created

**The passwords are public: do not use these images in production**, nor open their port outside of your machine.

## Usage

```bash
docker run -d --name spip-sql -p 127.0.0.1:3306:3306 -v spip-sql:/var/lib/mysql spip/sql:12.3
```

With Docker Compose and `spip/apache`:

```yml
services:
    sql:
        image: spip/sql:12.3
        volumes:
            - sql:/var/lib/mysql
    web:
        image: spip/apache:8.5
        depends_on:
            sql:
                condition: service_healthy
        ports:
            - "127.0.0.1:80:80"
        volumes:
            - ./:/var/www/html
volumes:
    sql:
```

Open `http://localhost/ecrire/`. Keep port 80 on both sides: during its installation, SPIP calls its own address to
check its `.htaccess` files. With another port on your machine, this check fails and `config/` is not protected.

During the installation of SPIP, choose MySQL with the host `sql`, and `spip` as login, password and database.

For tests, keep the data in memory: replace the volume with `tmpfs: [/var/lib/mysql]`. The data disappear with
the container.

## Settings

| Variable | Default |
|---|---|
| `MYSQL_DATABASE` | `spip` |
| `MYSQL_USER` | `spip` |
| `MYSQL_PASSWORD` | `spip` |
| `MYSQL_ROOT_PASSWORD` | `spip` |

- With MariaDB, the `MARIADB_*` names work too, and have priority.
- These variables are only read at the first start, when the data directory is empty.
- To use a `*_FILE` variable (secrets), empty the matching default: `MYSQL_PASSWORD=` with `MYSQL_PASSWORD_FILE=…`.
- Mount your own server settings in `/etc/mysql/conf.d/`: they are read after the ones of this image.

## Notes

- MySQL 9.7 has no `MD5()` function by default, like the official image. SPIP 4.5 uses it in a few queries, which fail
  on this version. To enable it for a test (text values only), once per volume:
  `docker exec spip-sql mysql -uroot -pspip -e "INSTALL COMPONENT 'file://component_classic_hashing'"`.
- Do not share a volume between MariaDB and MySQL: their data files are not compatible.
- Before moving a volume to a newer version of MariaDB, back up the database, then start the new version once with
  `MARIADB_AUTO_UPGRADE=1`. Going back to an older version is not supported by MariaDB.
- Images are built for `linux/amd64` and `linux/arm64`, except `5.7-mysql` (`linux/amd64` only).
