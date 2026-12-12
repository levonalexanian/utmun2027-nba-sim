# League frontend

For a first live launch, follow [Getting started](../README.md#getting-started) at the repository root to install the pinned tools, set up dependencies, migrate and seed the league. Run `make dev` there. Check `curl --fail http://127.0.0.1:5173/api/status` for season 2026 and phase `EXPANSION_DRAFT` on a fresh league.

HTTP is the default. To run the services separately, use `make dev-backend` at the root and `VITE_API_MODE=http npm run dev` in this folder. League Office requires the same-origin HTTP API. The server provides an SPA fallback for direct links when `STATIC_DIR` is set.

Run `VITE_API_MODE=mock npm run dev` to browse a read-only replay of selected responses from a seeded local season. Set `VITE_FIXTURE_PHASE` to `playoffs`, `draft`, or `on-the-clock` to inspect those projector states. The default recording includes sample team and player profiles and selected box scores. Mock mode also applies to builds and disables Office access.

The projector can open any of these paths directly.

- `/screen/standings`
- `/screen/bracket`
- `/screen/draft`
- `/screen/results`
- `/screen/popularity`

Append `?rotate=20` to rotate through the five views every 20 seconds. The projector shows results after League Office release.

Run `make check-frontend` from the repository root for the checks CI runs. From this folder, run `npm run lint` to check TypeScript, React Hooks and JSX accessibility, `npm run format:check` to check Prettier formatting, or `npm run format` to apply it. Prettier skips generated API recordings and the npm lockfile.

Typed ESLint uses the TypeScript 6 compiler API supported by typescript-eslint. `npm run typecheck` uses the TypeScript 7 compiler through the `typescript-native` package alias.

Run `npm test` and `VITE_API_MODE=http npm run build` to verify the frontend and produce a live build. The build includes type checking. Run `npm run typecheck` for a standalone check.

After installing dependencies, run `mise run setup-e2e` and `make e2e` at the repository root. The full three-day conference runs once in Chromium. Public, projector and focused Office layout checks run in Chromium and Firefox. The tests use a release build on loopback with a fresh scratch league. Set `E2E_SHOTS` to an absolute directory to save phase screenshots or `E2E_PORT` to change the default port of 18180.

Set `E2E_RESULTS_DIR` to choose where to save diagnostics. The printed **E2E diagnostics** directory contains the server log and a `playwright/` subdirectory with traces for failed tests. Setup can fail before a trace exists. The scratch league is deleted on exit.
