#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

PROJECT_NAME="${COMPOSE_PROJECT_NAME:-petalinux_20252}"
DOWNLOADS_VOLUME="${DOWNLOADS_VOLUME:-petalinux-downloads}"
SSTATE_VOLUME="${SSTATE_VOLUME:-petalinux-sstate}"
OUTPUT_DIR="${1:-$PROJECT_ROOT/cache-exports}"
TIMESTAMP="$(date +%Y%m%d_%H%M%S)"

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

export_volume() {
    local volume_name="$1"
    local archive_name="$2"

    if ! docker volume inspect "$volume_name" >/dev/null 2>&1; then
        echo "skip export: volume not found: $volume_name"
        return
    fi

    docker run --rm \
        -v "$volume_name:/source:ro" \
        -v "$(cd "$OUTPUT_DIR" && pwd):/backup" \
        ubuntu:22.04 \
        sh -lc "tar -czf /backup/${archive_name} -C /source ."
}

mkdir -p "$OUTPUT_DIR"
DOWNLOADS_VOLUME=$(resolve_volume_name "$DOWNLOADS_VOLUME")
SSTATE_VOLUME=$(resolve_volume_name "$SSTATE_VOLUME")

export_volume "$DOWNLOADS_VOLUME" "downloads-volume-${TIMESTAMP}.tar.gz"
export_volume "$SSTATE_VOLUME" "sstate-cache-volume-${TIMESTAMP}.tar.gz"

echo ""
echo "cache volume export completed"
echo "output directory: $(cd "$OUTPUT_DIR" && pwd)"
