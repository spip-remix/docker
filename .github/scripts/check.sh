#!/usr/bin/env bash
# Checks of a pull request, for .github/workflows/images.yml:
#   1. the "Supported tags" tables of docs/hub/*.md match docker-bake.hcl,
#   2. a new Zensical, pymarkdown or Python in spip/docs comes with a new version of the image.
#
# Environment:
#   BASE  commit to compare with (check 2)
#
# Locally: BASE=main .github/scripts/check.sh

set -euo pipefail

cd "$(dirname "$0")/../.."

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
STATUS=0

# 1. Tables of tags.
cp -R docs/hub "$TMP/hub"
docs/hub/tags.sh >/dev/null
if ! diff -r -u "$TMP/hub" docs/hub; then
    echo "::error::The tables of tags of docs/hub/*.md are outdated: run docs/hub/tags.sh and commit the result."
    STATUS=1
fi

# 2. Version of spip/docs.
docs_args() {
    docker buildx bake --file "$1" --print docs 2>/dev/null | jq -c '.target.docs.args'
}

if git show "${BASE:?}:docker-bake.hcl" >"$TMP/base.hcl" 2>/dev/null; then
    if ! jq -n -e \
        --argjson old "$(docs_args "$TMP/base.hcl")" \
        --argjson new "$(docs_args docker-bake.hcl)" '
        $old.VERSION != $new.VERSION
        or ($old | {ZENSICAL, PYMARKDOWN, PYTHON}) == ($new | {ZENSICAL, PYMARKDOWN, PYTHON})' >/dev/null; then
        echo "::error::Zensical, pymarkdown or Python changed in spip/docs: change also its version (DOCS.version in docker-bake.hcl)."
        STATUS=1
    fi
fi

exit "$STATUS"
