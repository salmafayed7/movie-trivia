# Key queries — Meme Battle (for the backend + scaling slide)

Source: `02-database.md` §5. Parameters use `:name` (psycopg2: `%(name)s`).
EXPLAIN plans come from `explain.sql`. Fill in the RDS column tomorrow from `explain_output.txt`.

| # | Query | Runs on | Index used | Local test (PG16, 5.7k votes) | RDS db.t3.micro |
|---|---|---|---|---|---|
| Q1 | Weekly leaderboard | every leaderboard view | `votes_time_idx` (range scan on this week) | 1.2 ms | ⏳ |
| Q2 | My memes | `/api/me/memes` | `memes_uploader_idx` (seq scan while the table is tiny) | 0.03 ms | ⏳ |
| Q3a | Weighted pick A | every `GET /battle` | none (scan + sort, O(memes)) | 0.08 ms | ⏳ |
| Q3b | Weighted pick B | every `GET /battle` | `one_vote_per_pair_per_user` for NOT EXISTS | 0.13 ms | ⏳ |
| Q4 | Vote transaction | every vote | `votes_battle_id_key` + `one_vote_per_pair_per_user` (checks), `memes_pkey` | 0.3 + 0.1 ms | ⏳ |
| Q5 | Housekeeping | cron / before demo | seq scan battles (fine, rare) | 2.2 ms | ⏳ |

Notes:
- With 200 memes, PostgreSQL picks a seq scan on `memes`. That's correct: it's cheaper than an index at that size.
- Q3 cost grows linearly with the number of memes (it sorts all of them by a random key). It's fine at hundreds or a few thousand memes. Future work: sample with `TABLESAMPLE` or keep a precomputed candidate list.

## Q1 — Weekly leaderboard (UTC, Monday–Sunday)
```sql
WITH w AS (SELECT date_trunc('week', now() AT TIME ZONE 'UTC') AT TIME ZONE 'UTC' AS start_ts)
SELECT m.id, m.url, m.caption, u.username AS uploader, COUNT(*) AS votes,
       ROW_NUMBER() OVER (ORDER BY COUNT(*) DESC, m.created_at ASC, m.id ASC) AS rank
FROM votes v
JOIN memes m ON m.id = v.winner_id
JOIN users u ON u.id = m.uploader_id, w
WHERE v.created_at >= w.start_ts AND v.created_at < w.start_ts + interval '7 days'
GROUP BY m.id, m.url, m.caption, u.username, m.created_at
ORDER BY votes DESC, m.created_at ASC, m.id ASC
LIMIT 50;
```
Counts `votes` rows by `created_at`, not `vote_count`. Ties are broken by the older meme, then the lower id, so the result is deterministic.

## Q2 — My memes
```sql
SELECT id, url, caption, vote_count AS votes FROM memes WHERE uploader_id = :uid ORDER BY created_at DESC;
```

## Q3 — Weighted random pair (weight 1/(1+vote_count))
```sql
SELECT id FROM memes WHERE uploader_id <> :uid ORDER BY random() ^ (1 + vote_count) DESC LIMIT 1;   -- meme A
SELECT m.id FROM memes m
WHERE m.uploader_id <> :uid AND m.id <> :a
  AND NOT EXISTS (SELECT 1 FROM votes v
                  WHERE v.voter_id = :uid AND v.pair_lo = LEAST(:a, m.id) AND v.pair_hi = GREATEST(:a, m.id))
ORDER BY random() ^ (1 + m.vote_count) DESC LIMIT 1;                                               -- meme B
```
If meme B returns no row, the user has already voted on every pair that includes A. Retry with a new A, or return "no more battles".

## Q4 — Vote (ONE transaction)
```sql
BEGIN;
INSERT INTO votes (battle_id, voter_id, winner_id, loser_id) VALUES (:battle, :uid, :winner, :loser);
UPDATE memes SET vote_count = vote_count + 1 WHERE id = :winner;
COMMIT;
```
- `unique_violation` (SQLSTATE 23505) → rollback → **HTTP 409**. The constraint name says why:
  - `votes_battle_id_key`: this battle was already voted (double-click or replayed request).
  - `one_vote_per_pair_per_user`: the user already voted on this pair, in either order.
- Two simultaneous requests: the second waits on the unique index entry, then fails with 23505. Only one can ever succeed.

## Q5 — Housekeeping (unvoted battles older than 2 days)
```sql
DELETE FROM battles b WHERE b.created_at < now() - interval '2 days'
  AND NOT EXISTS (SELECT 1 FROM votes v WHERE v.battle_id = b.id);
```
