#!/usr/bin/env bash
# Build the spip/docs image (Dockerfile.docs). Push it with: ./docs-build.sh push
set -euo pipefail

VERSION=1.0.0
ZENSICAL=0.1.4
PYTHON=3.15

MINOR="${VERSION%.*}"
MAJOR="${VERSION%%.*}"
TAGS=("spip/docs:${VERSION}" "spip/docs:${MINOR}" "spip/docs:${MAJOR}")

if [ "${1:-}" = "push" ]; then
    # Multi-platform build, pushed to Docker Hub with its provenance and SBOM.
    docker buildx build \
        --provenance=true --sbom=true \
        --platform linux/amd64,linux/arm64 \
        --build-arg VERSION="${VERSION}" \
        --build-arg ZENSICAL="${ZENSICAL}" \
        --build-arg PYTHON="${PYTHON}" \
        $(printf -- '-t %s ' "${TAGS[@]}") \
        -f Dockerfile.docs \
        --push .
else
    # Local build, for the current platform only.
    docker build \
        --build-arg VERSION="${VERSION}" \
        --build-arg ZENSICAL="${ZENSICAL}" \
        --build-arg PYTHON="${PYTHON}" \
        $(printf -- '-t %s ' "${TAGS[@]}") \
        -f Dockerfile.docs .
fi
