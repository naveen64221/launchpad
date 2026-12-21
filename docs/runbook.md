# FlashCart runbook

What to check, in order, when an alert fires. All commands assume `-n flashcart`.

## First 2 minutes (any alert)

```bash
kubectl -n flashcart get pods                       # anything not Running/Ready?
kubectl -n flashcart get events --sort-by=.lastTimestamp | tail -20
```

Then open the **FlashCart Overview** dashboard in Grafana.

## FlashCartApiDown

No API pod is ready.

1. `kubectl -n flashcart describe pod -l app=flashcart-api`: look at **Events**.
   - `ImagePullBackOff`: the image is missing. Rebuild with `scripts/build-images.sh`.
   - Stuck in `Init`: a dependency is down. Check `kubectl -n flashcart logs <pod> -c wait-for-dependencies`.
   - `CrashLoopBackOff`: go to step 2.
2. `kubectl -n flashcart logs -l app=flashcart-api --previous --tail=100`
   - Database errors: check the `flashcart-postgres` pod and the `flashcart-db` secret.
   - `OutOfMemoryError` or reason `OOMKilled`: raise `api.resources.limits.memory` in `values.yaml`.
3. If a bad deploy caused it, roll back: `helm rollback flashcart` (or revert the commit; Argo CD syncs it back).

## FlashCartHighErrorRate

More than 1% of requests fail with 5xx.

1. Dashboard panel **Requests per second by status**: which status codes, and since when?
2. `kubectl -n flashcart logs -l app=flashcart-api --tail=200 | grep -i error`
3. Usual causes: PostgreSQL or Redis down (check their pods), or a recent deploy (`helm history flashcart`).
4. Mitigate first (roll back or restart the broken dependency), investigate after.

## FlashCartSlowOrders

Order p95 is above 500 ms.

1. Dashboard **CPU per pod**: are the API pods at their limit? Check `kubectl -n flashcart get hpa`; is the autoscaler at `maxReplicas`?
2. **JVM heap used**: close to the limit means long garbage-collection pauses.
3. Check Redis and PostgreSQL latency (pod CPU, restarts).
4. Short term: raise `maxReplicas` or CPU limits. Long term: profile the slow endpoint.

## FlashCartPodRestarting

1. `kubectl -n flashcart get pods`: which pod, how many restarts?
2. `kubectl -n flashcart describe pod <pod>`: **Last State** shows the reason (`OOMKilled`, `Error`, liveness probe failed).
3. Liveness probe failures during heavy load can mean the probe is too strict or the pod is overloaded.

## After the incident

Write a short postmortem: timeline, impact (how much error budget was used), root cause, and follow-up actions. Blameless: focus on the system, not the person.
