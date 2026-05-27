#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

PROJECT_NAME="${COMPOSE_PROJECT_NAME:-petalinux_20252}"
DOWNLOADS_VOLUME="${DOWNLOADS_VOLUME:-petalinux-downloads}"
SSTATE_VOLUME="${SSTATE_VOLUME:-petalinux-sstate}"
ARCHIVE_DIR="${1:-$PROJECT_ROOT/cache-exports}"
DOWNLOADS_ARCHIVE="${DOWNLOADS_ARCHIVE:-}"
SSTATE_ARCHIVE="${SSTATE_ARCHIVE:-}"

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

find_latest_archive() {
    local pattern="$1"
    local result
    result=$(find "$ARCHIVE_DIR" -maxdepth 1 -type f -name "$pattern" | sort | tail -n 1 || true)
    echo "$result"
}

import_archive() {
    local archive_path="$1"
    local volume_name="$2"
    local label="$3"

    if [ -z "$archive_path" ]; then
        echo "skip ${label}: archive not provided"
        return
    fi

    if [ ! -f "$archive_path" ]; then
        echo "skip ${label}: archive not found: $archive_path"
        return
    fi

    echo "restoring ${label} volume from: $archive_path"
    docker run --rm \
        -v "$volume_name:/target" \
        -v "$(cd "$(dirname "$archive_path")" && pwd):/backup:ro" \
        ubuntu:22.04 \
        sh -lc "mkdir -p /target && tar -xzf /backup/$(basename "$archive_path") -C /target"
}

if [ ! -d "$ARCHIVE_DIR" ]; then
    echo "archive directory not found: $ARCHIVE_DIR"
    exit 1
fi

DOWNLOADS_VOLUME=$(resolve_volume_name "$DOWNLOADS_VOLUME")
SSTATE_VOLUME=$(resolve_volume_name "$SSTATE_VOLUME")
ensure_volume "$DOWNLOADS_VOLUME"
ensure_volume "$SSTATE_VOLUME"

if [ -z "$DOWNLOADS_ARCHIVE" ]; then
    DOWNLOADS_ARCHIVE=$(find_latest_archive 'downloads-volume-*.tar.gz')
fi

if [ -z "$SSTATE_ARCHIVE" ]; then
    SSTATE_ARCHIVE=$(find_latest_archive 'sstate-cache-volume-*.tar.gz')
fi

import_archive "$DOWNLOADS_ARCHIVE" "$DOWNLOADS_VOLUME" "downloads"
import_archive "$SSTATE_ARCHIVE" "$SSTATE_VOLUME" "sstate-cache"

echo ""
echo "cache archive import completed"
echo "downloads volume: $DOWNLOADS_VOLUME"
echo "sstate volume: $SSTATE_VOLUME"
