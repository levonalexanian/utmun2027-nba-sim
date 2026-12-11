import { Link, Route, Routes, useLocation } from "react-router";
import { PublicShell, useTheme } from "./ui/shell";
import { GamePage, SchedulePage, StandingsPage } from "./public/competition";
import { PlayerPage, PlayersPage, TeamPage, TeamsPage } from "./public/people";
import { PageTitle } from "./ui/ui";

export default function App() {
  const { pathname } = useLocation();
  const theme = useTheme(!/^\/(screen|office)(\/|$)/.test(pathname));
  return <PublicShell theme={theme}>
    <Routes>
      <Route index element={<PageTitle title="The League" detail="UTMUN 2027 basketball simulation" />} />
      <Route path="standings" element={<StandingsPage />} />
      <Route path="schedule" element={<SchedulePage />} />
      <Route path="games/:id" element={<GamePage />} />
      <Route path="teams" element={<TeamsPage />} />
      <Route path="teams/:abbr" element={<TeamPage />} />
      <Route path="players" element={<PlayersPage />} />
      <Route path="players/:slug" element={<PlayerPage />} />
      <Route path="*" element={<>
        <PageTitle title="Page unavailable" detail="Check the URL or return to the league home page." />
        <Link className="action w-fit" to="/">League home</Link>
      </>} />
    </Routes>
  </PublicShell>;
}
