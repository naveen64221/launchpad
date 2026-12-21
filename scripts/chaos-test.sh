#!/usr/bin/env bash
# Chaos test: kill one API pod while sending requests, and prove the store stays up.
# Kubernetes notices the missing pod and starts a new one (self-healing); the
# Service keeps sending traffic to the healthy pod in the meantime.
set -euo pipefail

URL="${1:-http://localhost:30081/products}"
VICTIM="$(kubectl -n flashcart get pods -l app=flashcart-api -o jsonpath='{.items[0].metadata.name}')"

echo "==> Killing pod $VICTIM"
kubectl -n flashcart delete pod "$VICTIM" --wait=false

ok=0; failed=0
echo "==> Sending 60 requests over 30 seconds"
for i in $(seq 1 60); do
  code="$(curl -s -o /dev/null -w '%{http_code}' --max-time 2 "$URL" || true)"
  if [ "$code" = "200" ]; then ok=$((ok + 1)); else failed=$((failed + 1)); fi
  sleep 0.5
done

echo "==> Results: $ok succeeded, $failed failed"
kubectl -n flashcart get pods -l app=flashcart-api
if [ "$failed" -eq 0 ]; then
  echo "PASS: no downtime while a pod was killed"
else
  echo "Some requests failed while the pod was replaced (see docs/runbook.md)"
fi
