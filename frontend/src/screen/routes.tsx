import { useEffect } from "react";
import { Link, Outlet, useLocation, useNavigate, useRoutes } from "react-router";
import { parseInteger } from "../public/data";
import { Empty } from "../ui/ui";
import { ScreenBracket, ScreenDraft, ScreenPopularity, ScreenResults, ScreenStandings } from "./boards";
import { ScreenShell } from "./screen";
import { ScreenTitle } from "./title";

const boards = [
  ["standings", ScreenStandings], ["bracket", ScreenBracket], ["draft", ScreenDraft],
  ["results", ScreenResults], ["popularity", ScreenPopularity],
] as const;

function Board({ BoardView, index }: { BoardView: (typeof boards)[number][1]; index: number }) {
  const { search } = useLocation();
  const navigate = useNavigate();
  const rotate = parseInteger(new URLSearchParams(search).get("rotate"), 5, 2_147_483);
  useEffect(() => {
    if (rotate === undefined) return;
    const [next] = boards[(index + 1) % boards.length];
    const id = window.setTimeout(() => navigate(`/screen/${next}${search}`, { replace: true }), rotate * 1_000);
    return () => window.clearTimeout(id);
  }, [index, navigate, rotate, search]);
  return <BoardView />;
}

const routes = [{
  element: <ScreenShell><Outlet /></ScreenShell>,
  children: [
    { index: true, element: <Board BoardView={ScreenStandings} index={0} /> },
    ...boards.map(([path, BoardView], index) => ({ path, element: <Board key={path} BoardView={BoardView} index={index} /> })),
    { path: "*", element: <>
      <ScreenTitle title="Projector view unavailable" /><Empty>
        <Link className="action" to="/screen/standings">Open standings</Link>
      </Empty>
    </> },
  ],
}];

export default function ScreenRoutes() {
  return useRoutes(routes);
}
