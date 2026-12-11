import { useEffect, useState, type ReactNode } from "react";
import { Link, useLocation, useNavigate } from "react-router";
import { api } from "../api/client";
import { useQuery } from "../api/use-query";
import { Bracket } from "../public/playoffs";
import { useTeams } from "../public/competition";
import { groupLabel } from "../public/components";
import { fraction, missing } from "../ui/format";
import { QueryView } from "../ui/query-view";
import { StatusProvider } from "../ui/status";
import { Empty, TeamChip } from "../ui/ui";

export const screens = ["standings", "bracket", "draft", "results", "popularity"];

export function ScreenTitle({ title, detail }: { title: string; detail?: ReactNode }) {
  return <div className="screen-title">
    <h1>{title}</h1>
    {detail && <div className="screen-title-detail">{detail}</div>}
  </div>;
}

function ScreenStandings() {
  const query = useQuery("screen-standings", api.standings, 5000, 600);
  const { names } = useTeams();
  return <>
    <ScreenTitle title="League standings" detail="Regular season" />
    <QueryView query={query} rows={12}>{({ conferences }) => <div className="screen-standings">
      {conferences.map(({ conference, teams }) => <section key={conference} className="panel">
        <h2>{groupLabel(conference)}</h2>
        <table className="screen-table">
          <caption className="sr-only">{groupLabel(conference)} standings</caption>
          <thead><tr>{["Seed", "Team", "W", "L", "Pct", "GB", "Strk"].map((heading) => <th key={heading} scope="col">{heading}</th>)}</tr></thead>
          <tbody>{teams.map((row) => <tr key={row.team} className={row.seed === 6 ? "screen-cut" : row.seed === 10 ? "screen-cut-dashed" : undefined}>
            <td>{row.seed}</td><th scope="row"><TeamChip abbr={row.team} /><span>{names[row.team] ?? row.team}</span></th>
            <td>{row.wins}</td><td>{row.losses}</td><td>{fraction(row.winPct)}</td>
            <td>{row.gamesBack ? row.gamesBack.toFixed(1) : missing}</td>
            <td className={row.streak?.startsWith("W") ? "text-win" : row.streak ? "text-loss" : ""}>{row.streak ?? missing}</td>
          </tr>)}</tbody>
        </table>
        <div className="screen-table-key">
          <span><i />Playoffs 1–6</span><span><i />Play-in 7–10</span>
        </div>
      </section>)}
    </div>}</QueryView>
  </>;
}

function ScreenBracket() {
  const query = useQuery("screen-bracket", api.playoffs, 5000, 600);
  return <>
    <ScreenTitle title="Playoff bracket" detail="Best of seven" />
    <QueryView query={query}>{({ series, playIn }) => <>
      {!!playIn.length && <div className="screen-playin">
        <h2>Play-in</h2>
        {playIn.slice(0, 6).map((game) => <div className="panel" key={game.id}>
          <TeamChip abbr={game.awayTeam} />{game.revealed ? game.awayScore : missing}
          <TeamChip abbr={game.homeTeam} />{game.revealed ? game.homeScore : missing}
        </div>)}
      </div>}
      <Bracket series={series} projector />
    </>}</QueryView>
  </>;
}

export function ScreenShell({ view, children }: { view: string; children?: ReactNode }) {
  const { search } = useLocation();
  const navigate = useNavigate();
  const [scale, setScale] = useState(() => Math.min(window.innerWidth / 1920, window.innerHeight / 1080));
  const rotate = Number(new URLSearchParams(search).get("rotate"));
  useEffect(() => {
    function resize() { setScale(Math.min(window.innerWidth / 1920, window.innerHeight / 1080)); }
    window.addEventListener("resize", resize);
    return () => window.removeEventListener("resize", resize);
  }, []);
  useEffect(() => {
    if (!Number.isFinite(rotate) || rotate <= 0 || !screens.includes(view)) return;
    const id = window.setTimeout(() => {
      const next = screens[(screens.indexOf(view) + 1) % screens.length];
      navigate(`/screen/${next}${search}`, { replace: true });
    }, Math.min(rotate * 1000, 2_147_483_647));
    return () => window.clearTimeout(id);
  }, [navigate, rotate, search, view]);
  return <div className="projection-viewport">
    <div className="projection-canvas" style={{ transform: `translate(-50%, -50%) scale(${scale})` }}>
      <StatusProvider projector><main className="projection-main" key={view}>
        {view === "standings" ? <ScreenStandings /> : view === "bracket" ? <ScreenBracket /> : children ?? <>
          <ScreenTitle title="Projector view unavailable" /><Empty>
            <Link className="action" to="/screen/standings">Open standings</Link>
          </Empty>
        </>}
      </main></StatusProvider>
    </div>
  </div>;
}
