# FlashCart service level objectives (SLOs)

An SLO is a reliability target that users would notice if we missed it. The error budget is the amount of failure the target allows; when it is used up, reliability work comes before new features.

| SLI (what we measure) | SLO (target, 30 days) | Error budget | Prometheus |
|---|---|---|---|
| **Availability:** share of API requests that do not fail with 5xx | **99.5%** | 0.5% of requests (about 3.6 hours of full outage per month) | `flashcart:availability:ratio_rate5m` |
| **Latency:** 95th percentile of `POST /orders` | **under 500 ms** | 5% of orders may be slower | `flashcart:latency_p95:seconds_rate5m` |
| **Correctness:** units sold never exceed stock | **100%** (no budget) | none | Checked by the k6 load test in the FlashCart repo |

Note: `409 Sold out` is a correct answer, not an error, so it does not count against availability.

## Alerts

| Alert | Fires when | Severity |
|---|---|---|
| `FlashCartApiDown` | no API pod available for 2 minutes | critical |
| `FlashCartHighErrorRate` | availability under 99% for 5 minutes (burning budget fast) | critical |
| `FlashCartSlowOrders` | order p95 over 500 ms for 10 minutes | warning |
| `FlashCartPodRestarting` | any pod restarts more than 3 times in 15 minutes | warning |

Each alert links to its section in [runbook.md](runbook.md).
