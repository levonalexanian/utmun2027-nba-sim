import { lazy, Suspense } from "react";
import { Link, Route, Routes, useLocation } from "react-router";
import { GamePage, SchedulePage, StandingsPage } from "./public/competition";
import { DraftPage } from "./public/draft";
import { FreeAgentsPage, HomePage, LeadersPage, PopularityPage, TransactionsPage } from "./public/league";
import { PlayerPage, PlayersPage, TeamPage, TeamsPage } from "./public/people";
import { PlayoffsPage } from "./public/playoffs";
import { PublicShell, useTheme } from "./ui/shell";
import { PageTitle, Skeleton } from "./ui/ui";

const Screen = lazy(() => import("./screen/routes"));

export default function App() {
  const { pathname } = useLocation();
  const isScreen = /^\/screen(\/|$)/.test(pathname);
  const theme = useTheme(!isScreen);

  if (isScreen) return <Suspense fallback={<main className="wrap py-8"><Skeleton /></main>}>
    <Screen />
  </Suspense>;

  return <PublicShell theme={theme}>
    <Routes>
      <Route index element={<HomePage />} />
      <Route path="standings" element={<StandingsPage />} />
      <Route path="schedule" element={<SchedulePage />} />
      <Route path="games/:id" element={<GamePage />} />
      <Route path="teams" element={<TeamsPage />} />
      <Route path="teams/:abbr" element={<TeamPage />} />
      <Route path="players" element={<PlayersPage />} />
      <Route path="players/:slug" element={<PlayerPage />} />
      <Route path="leaders" element={<LeadersPage />} />
      <Route path="playoffs" element={<PlayoffsPage />} />
      <Route path="draft" element={<DraftPage />} />
      <Route path="free-agents" element={<FreeAgentsPage />} />
      <Route path="transactions" element={<TransactionsPage />} />
      <Route path="popularity" element={<PopularityPage />} />
      <Route path="*" element={<>
        <PageTitle title="Page unavailable" detail="Check the URL or return to the league home page." />
        <Link className="action w-fit" to="/">League home</Link>
      </>} />
    </Routes>
  </PublicShell>;
}
