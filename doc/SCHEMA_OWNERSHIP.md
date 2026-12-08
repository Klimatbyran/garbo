# Schema ownership (Garbo — frozen)

**Clark owns Prisma migrations for the Unearth source-of-truth database.**

Garbo no longer runs `prisma migrate deploy` in Kubernetes. This repo keeps `prisma/migrations` as a **frozen archive** (useful when cloning a Klimatkollen Swedish legacy DB from the shared history). Do **not** add new migration folders here for the live Unearth DB.

## Rules

| Action                                           | Where                                                                |
| ------------------------------------------------ | -------------------------------------------------------------------- |
| New columns / tables on the live Unearth SoR DB  | **UnearthData/clark** only                                           |
| Deploy-time `migrate deploy`                     | Clark API `db-migration` initContainer                               |
| Mirror models for `prisma generate` in this repo | Optional / as needed for Garbo compile — no SQL                      |
| Klimatkollen Swedish legacy DB                   | Separate Postgres; start from this frozen history or a filtered dump |

## Merge order

1. Clark PR that adds `prisma/migrations` + initContainer must be **deployed first**.
2. Then merge **this** change (remove Garbo initContainer).
3. After that, any schema change that lands only in Garbo will **not** reach prod/stage automatically — treat that as a bug.

Companion docs: Clark `doc/SCHEMA_OWNERSHIP.md`, UN-10 follow-ups.
