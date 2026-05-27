#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
COMPOSE_FILE="$PROJECT_ROOT/docker-compose.yml"
SHARE_DIR="$PROJECT_ROOT/share"

mkdir -p "$SHARE_DIR"

echo "=========================================="
echo "PetaLinux Container Startup Script"
echo "=========================================="

echo "Using Docker bridge network"
echo "Share directory: $SHARE_DIR"

echo "Starting PetaLinux container..."
docker compose -f "$COMPOSE_FILE" up -d

echo ""
echo "=========================================="
echo "Container started successfully!"
echo ""
echo "Container name: petalinux-2025.2"
echo "Access methods:"
echo "  - Local shell:        docker exec -it petalinux-2025.2 bash"
echo "  - VSCode:             Use Dev Container"
echo "  - Proxy variables:    HTTP_PROXY / HTTPS_PROXY / ALL_PROXY / NO_PROXY"
echo "=========================================="
