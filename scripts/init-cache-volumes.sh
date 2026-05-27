#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

PROJECT_NAME="${COMPOSE_PROJECT_NAME:-petalinux_20252}"
DOWNLOADS_VOLUME="${DOWNLOADS_VOLUME:-petalinux-downloads}"
SSTATE_VOLUME="${SSTATE_VOLUME:-petalinux-sstate}"
DOWNLOADS_SOURCE="${1:-$PROJECT_ROOT/downloads}"
SSTATE_SOURCE="${2:-$PROJECT_ROOT/sstate-cache}"

if ! command -v docker >/dev/null 2>&1; then
    echo "docker command not found"
    exit 1
fi

resolve_volume_name() {
    local short_name="$1"
    local composed_name="${PROJECT_NAME}_${short_name}"

    if docker volume inspect "$composed_name" >/dev/null 2>&1; then
        echo "$composed_name"
        return
    fi

    if docker volume inspect "$short_name" >/dev/null 2>&1; then
        echo "$short_name"
        return
    fi

    echo "$composed_name"
}

ensure_volume() {
    local volume_name="$1"
    if ! docker volume inspect "$volume_name" >/dev/null 2>&1; then
        docker volume create "$volume_name" >/dev/null
    fi
}

copy_into_volume() {
    local source_dir="$1"
    local volume_name="$2"
    local label="$3"

    if [ ! -d "$source_dir" ]; then
        echo "skip ${label}: source directory not found: $source_dir"
        return
    fi

    echo "initializing ${label} volume from: $source_dir"
    docker run --rm \
        -v "$volume_name:/target" \
        -v "$(cd "$source_dir" && pwd):/source:ro" \
        ubuntu:22.04 \
        sh -lc 'mkdir -p /target && cp -a /source/. /target/'
}

DOWNLOADS_VOLUME=$(resolve_volume_name "$DOWNLOADS_VOLUME")
SSTATE_VOLUME=$(resolve_volume_name "$SSTATE_VOLUME")

ensure_volume "$DOWNLOADS_VOLUME"
ensure_volume "$SSTATE_VOLUME"

copy_into_volume "$DOWNLOADS_SOURCE" "$DOWNLOADS_VOLUME" "downloads"
copy_into_volume "$SSTATE_SOURCE" "$SSTATE_VOLUME" "sstate-cache"

echo ""
echo "cache volume initialization completed"
echo "downloads volume: $DOWNLOADS_VOLUME"
echo "sstate volume: $SSTATE_VOLUME"
