#!/usr/bin/env bash
# Regenerates the "Supported tags" tables of the Docker Hub overviews (docs/hub/*.md)
# from docker-bake.hcl, between the <!-- tags:start --> and <!-- tags:end --> markers.
#
# Only the maintained versions (group "maintained" of docker-bake.hcl) and the current
# version of spip/docs are listed: older tags stay on Docker Hub but are not rebuilt anymore.
#
# Usage: docs/hub/tags.sh

set -euo pipefail

cd "$(dirname "$0")/../.."

BAKE="$(docker buildx bake --print maintained docs 2>/dev/null)"

# Table of spip/docs: tags, Zensical, pymarkdown and Python versions.
docs_table() {
    jq -r '
        .target.docs
        | "| Tags | Zensical | pymarkdown | Python |\n|---|---|---|---|",
          "| " + (.tags | map("`" + split(":")[1] + "`") | reverse | join(", "))
            + " | " + .args.ZENSICAL + " | " + .args.PYMARKDOWN + " | " + .args.PYTHON + " |"
    ' <<< "${BAKE}"
}

# Table of spip/sql: tags and server versions, MariaDB then MySQL.
sql_table() {
    jq -r '
        def by_version: sort_by(.version | split(".") | map(tonumber)) | reverse;
        [.target | to_entries[] | select(.key | startswith("sql-")) | .value
            | {
                tags: (.tags | map(split(":")[1])),
                server: (if .args.MYSQL then "MySQL" else "MariaDB" end),
                version: (.args.MYSQL // .args.MARIADB)
              }]
        | "| Tags | Server | Notes |\n|---|---|---|",
          ((map(select(.server == "MariaDB")) | by_version), (map(select(.server == "MySQL")) | by_version)
            | .[]
            | "| " + (.tags | map("`" + . + "`") | join(", "))
              + " | " + .server + " " + .version
              + " | LTS" + (if .tags | any(. == "latest") then ", default tag" else "" end)
              + " |")
    ' <<< "${BAKE}"
}

table() {
    jq -r --arg role "$1" '
        [.target | to_entries[] | select(.key | startswith($role + "-")) | .value
            | {
                version: (.tags[0] | split(":")[1]),
                php: .args.PHP,
                latest: (.tags | any(endswith(":latest"))),
                xdebug: (.args.XDEBUG // "0"),
                pcov: ((.args.EXTRA_EXTS // "") + " " + (.args.PIE_EXTS // "") | test("pcov"))
              }]
        | sort_by(.version | split(".") | map(tonumber? // 0))
        | reverse
        | (if $role == "tools"
            then "| Tags | PHP | Notes |\n|---|---|---|"
            else "| Tags | PHP | Xdebug | Notes |\n|---|---|---|---|"
          end),
          (.[]
            | ((.version | split(".") | map(tonumber? // 0)) >= [8, 6]) as $zts
            | "| `" + .version + "`, `" + .php + "`" + (if .latest then ", `latest`" else "" end)
              + " | " + .php
              + (if $role == "tools" then "" else " | " + (if .xdebug == "0" then "not available yet" else .xdebug end) end)
              + " | " + ([
                  (if $zts then "ZTS build (official image)" else empty end),
                  (if $role == "tools" and (.pcov | not)
                    then "no pcov yet: no `test-coverage`" else empty end),
                  (if .latest then "default tag" else empty end)
                ] | join(", "))
              + " |")
    ' <<< "${BAKE}"
}

for role in tools fpm apache sql docs; do
    file="docs/hub/${role}.md"
    tmp="$(mktemp)"
    case "${role}" in
        docs) docs_table ;;
        sql) sql_table ;;
        *) table "${role}" ;;
    esac > "${tmp}.table"
    awk -v table="${tmp}.table" '
        /<!-- tags:start -->/ { print; while ((getline line < table) > 0) print line; skip = 1; next }
        /<!-- tags:end -->/ { skip = 0 }
        !skip { print }
    ' "${file}" > "${tmp}"
    mv "${tmp}" "${file}"
    rm -f "${tmp}.table"
    echo "${file} updated"
done
