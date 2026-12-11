# League frontend

Use the repository's pinned Node version. Run `make dev-backend` at the repo root and `npm ci` followed by `VITE_API_MODE=http npm run dev` in this folder. The League Office and production builds use the same-origin HTTP API. The server provides an SPA fallback for direct links when `STATIC_DIR` is set.

Run `VITE_API_MODE=mock npm run dev` to browse a read-only replay of selected responses from a seeded local season. Set `VITE_FIXTURE_PHASE` to `playoffs`, `draft`, or `on-the-clock` to inspect those projector states. The default recording includes sample team and player profiles and selected box scores. Use the live backend for the full league and Office workflows.

The projector can open any of these paths directly.

- `/screen/standings`
- `/screen/bracket`
- `/screen/draft`
- `/screen/results`
- `/screen/popularity`

Append `?rotate=20` to rotate through the five views every 20 seconds. The projector shows results after League Office release.

Run `npm test`, `npm run typecheck`, and `npm run build` for frontend verification.

From the repository root, run `mise run setup-e2e` after installing dependencies, then `make e2e`.
The test starts a release build on loopback with a fresh scratch league and drives all three
conference days in Chromium. Set `E2E_SHOTS` to an absolute directory to save phase screenshots,
or set `E2E_PORT` if port 18180 is already in use. Failed runs print the scratch directory
containing the Playwright trace.
