## Background jobs in Node: landscape (2026-11)
Six approach families; Redis and Postgres queues are established, durable workflow engines are growing fast.

| Approach | Examples | Who uses it | Works when | Breaks when | Maturity | Evidence |
|---|---|---|---|---|---|---|
| Redis-backed queue | BullMQ, Bee-Queue | Many SaaS teams, high-volume consumer apps | Need throughput, delays, rate limits, already run Redis | Redis not persisted or evicting; extra infra to operate | Established | A |
| Postgres-backed queue | pg-boss, Graphile Worker | Small teams, apps already on Postgres | Job volume up to a few hundred per second, want jobs in the same transaction as data | Very high throughput; vacuum pressure on the jobs table | Established | B |
| Managed cloud queue | AWS SQS + Lambda/ECS, Google Cloud Tasks | Teams on AWS/GCP | High volume, compliance needs managed services, ops team small | Vendor lock-in, local dev harder, 15-min Lambda limit | Established | A |
| Durable workflow engine | Temporal, Inngest, Trigger.dev, Restate | Fintech, AI agent pipelines | Long multi-step flows needing retries and state | Simple fire-and-forget jobs; learning curve; Temporal self-hosting is heavy | Growing | B |
| Cron / scheduler only | node-cron, platform cron (Vercel, Render) | Prototypes, internal tools | Few periodic tasks | Retries, concurrency, anything event-driven | Established | B |
| In-process async | setImmediate, worker_threads | Very small apps | Work tolerates loss on restart | Any job that must not be lost | Established | C |

Experts disagree on: Postgres as a queue at scale (works vs. vacuum and lock contention).
Sources: vendor docs (marked), engineering blogs, HN threads 2023-2026, pg-boss and BullMQ issue trackers.
