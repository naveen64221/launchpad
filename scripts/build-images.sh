#!/usr/bin/env bash
# Builds the 3 FlashCart images from the flashcart repo.
# Docker Desktop's Kubernetes can use these local images directly (no registry needed).
# Usage: ./scripts/build-images.sh [path-to-flashcart-repo]
set -euo pipefail

FLASHCART_DIR="${1:-../flashcart}"

echo "==> Building flashcart-api (Java Spring Boot)"
docker build -t flashcart-api:local "$FLASHCART_DIR"

echo "==> Building flashcart-pipeline (Python)"
docker build -t flashcart-pipeline:local "$FLASHCART_DIR/pipeline"

echo "==> Building flashcart-web (React + nginx)"
docker build -t flashcart-web:local "$FLASHCART_DIR/frontend"

echo "==> Done"
docker images | grep -E "^flashcart-(api|pipeline|web) "
