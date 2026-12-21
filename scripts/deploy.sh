#!/usr/bin/env bash
# Deploys FlashCart with Helm directly (good for a first test).
# For GitOps, apply platform/argocd-app.yaml instead and let Argo CD deploy.
set -euo pipefail
cd "$(dirname "$0")/.."

helm lint charts/flashcart
helm upgrade --install flashcart charts/flashcart --namespace flashcart --create-namespace

echo "==> Waiting for pods (first start takes 1-3 minutes)"
for d in flashcart-redis flashcart-kafka flashcart-api flashcart-pipeline flashcart-web; do
  kubectl -n flashcart rollout status deploy/$d --timeout=5m
done
kubectl -n flashcart rollout status statefulset/flashcart-postgres --timeout=5m

echo
kubectl -n flashcart get pods
echo
echo "Store:  http://localhost:30080"
echo "API:    http://localhost:30081/actuator/health"
