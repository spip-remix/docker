#!/usr/bin/env bash
# Lists the images to build and publish, for .github/workflows/images.yml.
#
# Environment:
#   EVENT      pull_request, push, schedule or workflow_dispatch
#   BASE HEAD  commits to compare (pull_request, push)
#   REQUESTED  targets or groups of docker-bake.hcl, space separated (workflow_dispatch)
#   OVERVIEWS  "true" to update all the Docker Hub overviews (workflow_dispatch)
#
#   pull_request, push   targets affected by the changes between BASE and HEAD,
#                        plus a control build when the workflow changes (pull_request only)
#   schedule             group "default": maintained images and spip/docs
#   workflow_dispatch    REQUESTED
#
# Outputs (in $GITHUB_OUTPUT, or printed):
#   targets    [{target, image, tags, platforms}]: one multi-platform image each
#   build      [{target, image, platform, arch, runner}]: one build job each
#   overviews  [repository]: Docker Hub overviews to update (docs/hub/<repository>.md)
#
# Locally: EVENT=pull_request BASE=main HEAD=HEAD .github/scripts/targets.sh

set -euo pipefail

cd "$(dirname "$0")/../.."

# Targets that may be rebuilt: the legacy versions only when their own entry changes.
CANDIDATES=(maintained legacy docs)
# Control build when the workflow changes in a pull request.
CONTROL=(tools-8-5 fpm-8-5 apache-8-5 sql-12-3 docs)

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# Resolved configuration (JSON) of some targets of a bake file.
bake_print() {
    local file="$1"
    shift
    docker buildx bake --file "$file" --print "$@" 2>/dev/null
}

# Target names of a bake file, groups expanded.
bake_names() {
    local file="$1"
    shift
    bake_print "$file" "$@" | jq -r '.target | keys[]'
}

# Targets affected by the changes between BASE and HEAD.
affected() {
    git show "$HEAD:docker-bake.hcl" >"$TMP/head.hcl"

    # 1. Entries of docker-bake.hcl that changed (context is a path, it depends on the file location).
    if git show "$BASE:docker-bake.hcl" >"$TMP/base.hcl" 2>/dev/null; then
        jq -n -r \
            --argjson base "$(bake_print "$TMP/base.hcl" "${CANDIDATES[@]}")" \
            --argjson head "$(bake_print "$TMP/head.hcl" "${CANDIDATES[@]}")" '
            $base.target as $old
            | $head.target | to_entries[]
            | select((.value | del(.context)) != ($old[.key] // {} | del(.context)))
            | .key'
    else
        bake_names "$TMP/head.hcl" maintained docs
    fi

    # 2. Files used by the images: only the maintained images and spip/docs are rebuilt.
    local roles=() file
    while read -r file; do
        case "$file" in
            Dockerfile | Makefile | .jq/*) roles+=(tools) ;;
            Dockerfile.fpm-alpine | spip.conf) roles+=(fpm) ;;
            Dockerfile.apache) roles+=(apache) ;;
            Dockerfile.mariadb | Dockerfile.mysql | spip.cnf) roles+=(sql) ;;
            xdebug.ini) roles+=(fpm apache) ;;
            spip.ini) roles+=(tools fpm apache) ;;
            Dockerfile.docs | Makefile.docs | pymarkdown.docs.json | spip-docs/*) roles+=(docs) ;;
            .github/workflows/images.yml | .github/scripts/*)
                if [ "$EVENT" = pull_request ]; then printf '%s\n' "${CONTROL[@]}"; fi ;;
        esac
    done < <(git diff --name-only "$BASE" "$HEAD")

    if [ "${#roles[@]}" -gt 0 ]; then
        bake_names "$TMP/head.hcl" maintained docs \
            | grep -E "^($(printf '%s|' "${roles[@]}" | sed 's/|$//'))(-|$)" || true
    fi
}

# Docker Hub overviews changed between BASE and HEAD.
changed_overviews() {
    git diff --name-only "$BASE" "$HEAD" -- 'docs/hub/*.md' | sed -E 's#^docs/hub/(.*)\.md$#\1#'
}

FILE=docker-bake.hcl
OVERVIEW_LIST=""
case "${EVENT:?}" in
    pull_request | push)
        LIST="$(affected | sort -u)"
        FILE="$TMP/head.hcl"
        if [ "$EVENT" = push ]; then OVERVIEW_LIST="$(changed_overviews)"; fi
        ;;
    schedule)
        LIST="$(bake_names "$FILE" default)"
        ;;
    workflow_dispatch)
        if ! [[ "${REQUESTED:?}" =~ ^[a-z0-9\ -]+$ ]]; then
            echo "Invalid targets: $REQUESTED" >&2
            exit 1
        fi
        # shellcheck disable=SC2086 # one word per target
        LIST="$(bake_names "$FILE" $REQUESTED)"
        if [ "${OVERVIEWS:-false}" = true ]; then
            OVERVIEW_LIST="$(find docs/hub -name '*.md' | sed -E 's#^docs/hub/(.*)\.md$#\1#' | sort)"
        fi
        ;;
    *)
        echo "Unknown event: $EVENT" >&2
        exit 1
        ;;
esac

if [ -n "$LIST" ]; then
    # shellcheck disable=SC2086 # one word per target
    CONFIG="$(bake_print "$FILE" $LIST)"
else
    CONFIG='{"target": {}}'
fi

TARGETS="$(jq -c '
    [.target | to_entries[] | {
        target: .key,
        image: (.value.tags[0] | split(":")[0]),
        tags: .value.tags,
        platforms: (.value.platforms | length)
    }]' <<<"$CONFIG")"

BUILD="$(jq -c '
    [.target | to_entries[] | .key as $target | .value as $t | $t.platforms[] | {
        target: $target,
        image: ($t.tags[0] | split(":")[0]),
        platform: .,
        arch: (split("/")[1]),
        runner: (if . == "linux/arm64" then "ubuntu-24.04-arm" else "ubuntu-latest" end)
    }]' <<<"$CONFIG")"

OVERVIEWS_JSON="$(jq -R -s -c 'split("\n") | map(select(length > 0))' <<<"$OVERVIEW_LIST")"

{
    echo "targets=$TARGETS"
    echo "build=$BUILD"
    echo "overviews=$OVERVIEWS_JSON"
} >>"${GITHUB_OUTPUT:-/dev/stdout}"
