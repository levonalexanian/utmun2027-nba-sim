# Demo recordings

Regular season includes the opening draft, the player catalog, selected team and player profiles, days 1–8 and the corresponding box scores. The draft scenes share a single opening board. The first selection and its resulting profile and clock position are recorded as a delta. Playoffs shows the postseason rehearsal through day 214 and includes the boxes linked from the bracket. A route absent from a phase returns a recorded-demo 404.

To refresh, start two loopback servers running the current backend. Use separate scratch databases and snapshot directories. Seed one database with `make db-fresh DB_PATH=/absolute/scratch/opening.db SEED_CHECK_MODE=full`. For the other, use a copy of the 2026 rehearsal checkpoint with the released day 214 Milwaukee–Clippers outcome. The capture advances the opening scratch through expansion, both draft rounds and the first week, then records a popularity change. The playoff server is read-only for this run.

```bash
CAPTURE_ADMIN_TOKEN="$scratch_token" node frontend/src/api/fixtures/capture.mjs \
  http://127.0.0.1:18739 http://127.0.0.1:18740
npm --prefix frontend test
```
