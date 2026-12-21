#!/usr/bin/env bash
# Installs the platform tools into the local Kubernetes cluster:
#   metrics-server (for autoscaling), Prometheus + Grafana (monitoring),
#   Kyverno (policy as code), Argo CD (GitOps), and the FlashCart database secret.
set -euo pipefail
cd "$(dirname "$0")/.."

echo "==> Adding Helm chart repositories"
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts >/dev/null
helm repo add metrics-server https://kubernetes-sigs.github.io/metrics-server/ >/dev/null
helm repo add kyverno https://kyverno.github.io/kyverno/ >/dev/null
helm repo update >/dev/null

echo "==> metrics-server (lets the autoscaler see CPU usage)"
helm upgrade --install metrics-server metrics-server/metrics-server \
  --namespace kube-system \
  --set 'args={--kubelet-insecure-tls}' --wait

echo "==> Prometheus + Grafana (kube-prometheus-stack)"
helm upgrade --install monitoring prometheus-community/kube-prometheus-stack \
  --namespace monitoring --create-namespace \
  -f platform/monitoring-values.yaml

echo "==> Kyverno (policy as code)"
helm upgrade --install kyverno kyverno/kyverno \
  --namespace kyverno --create-namespace
kubectl -n kyverno wait --for=condition=Available deployment --all --timeout=10m
kubectl apply -f platform/kyverno-policies.yaml

echo "==> Argo CD (GitOps)"
kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -
kubectl apply -n argocd --server-side --force-conflicts \
  -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
kubectl -n argocd rollout status deploy/argocd-server --timeout=5m

echo "==> FlashCart namespace and database secret (created here, never stored in Git)"
kubectl create namespace flashcart --dry-run=client -o yaml | kubectl apply -f -
if ! kubectl -n flashcart get secret flashcart-db >/dev/null 2>&1; then
  PASSWORD="$(head -c 18 /dev/urandom | base64 | tr -dc 'A-Za-z0-9' | head -c 24)"
  kubectl -n flashcart create secret generic flashcart-db --from-literal=password="$PASSWORD"
  echo "    created secret flashcart-db"
else
  echo "    secret flashcart-db already exists, keeping it"
fi

echo "==> Platform ready"
kubectl get pods -A | grep -E "monitoring|kyverno|argocd|metrics-server" | head -30
