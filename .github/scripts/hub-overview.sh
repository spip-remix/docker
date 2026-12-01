#!/usr/bin/env bash
# Updates the overview of a Docker Hub repository from docs/hub/<repository>.md.
#
# Usage: hub-overview.sh <repository>
#
# Environment:
#   DOCKERHUB_USERNAME  namespace (organization) of the repositories: spip
#   DOCKERHUB_TOKEN     organization access token, with the "Repository Edit" scope
#
# The organization access tokens are refused by the legacy route /v2/repositories/,
# used by the usual actions: this script uses /v2/namespaces/ instead.

set -euo pipefail

cd "$(dirname "$0")/../.."

REPOSITORY="${1:?Usage: hub-overview.sh <repository>}"
FILE="docs/hub/$REPOSITORY.md"
API=https://hub.docker.com/v2

# Short-lived bearer token (10 minutes).
TOKEN="$(jq -n --arg id "${DOCKERHUB_USERNAME:?}" --arg secret "${DOCKERHUB_TOKEN:?}" \
    '{identifier: $id, secret: $secret}' \
    | curl -sSf -X POST -H 'Content-Type: application/json' --data @- "$API/auth/token" \
    | jq -r .access_token)"
echo "::add-mask::$TOKEN"

jq -n --rawfile overview "$FILE" '{full_description: $overview}' \
    | curl -sSf -X PATCH \
        -H "Authorization: Bearer $TOKEN" \
        -H 'Content-Type: application/json' \
        --data @- \
        "$API/namespaces/$DOCKERHUB_USERNAME/repositories/$REPOSITORY" \
    | jq '{name, namespace, last_updated}'
