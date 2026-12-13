import { useEffect, useState } from "react";
import {
  Link,
  Outlet,
  useLocation,
  useNavigate,
  useRoutes,
} from "react-router";
import { parseInteger } from "../public/data";
import { Empty } from "../ui/ui";
import {
  ScreenBracket,
  ScreenDraft,
  ScreenPopularity,
  ScreenResults,
  ScreenStandings,
} from "./boards";
import { ScreenShell } from "./screen";
import { ScreenTitle } from "./title";

const boards = [
  ["standings", ScreenStandings],
  ["bracket", ScreenBracket],
  ["draft", ScreenDraft],
  ["results", ScreenResults],
  ["popularity", ScreenPopularity],
] as const;

function Board({
  BoardView,
  index,
}: {
  BoardView: (typeof boards)[number][1];
  index: number;
}) {
  const { search } = useLocation();
  const navigate = useNavigate();
  const rotate = parseInteger(
    new URLSearchParams(search).get("rotate"),
    5,
    2_147_483,
  );
  const [playing, setPlaying] = useState(false);
  const [due, setDue] = useState(false);
  useEffect(() => {
    if (rotate === undefined) return;
    const delay = rotate * 1_000;
    let timer: number | undefined;
    function restart() {
      window.clearTimeout(timer);
      setDue(false);
      if (!document.hidden)
        timer = window.setTimeout(() => {
          setDue(true);
        }, delay);
    }
    restart();
    document.addEventListener("visibilitychange", restart);
    return () => {
      window.clearTimeout(timer);
      document.removeEventListener("visibilitychange", restart);
    };
  }, [rotate, search]);
  useEffect(() => {
    if (!due || playing || document.hidden) return;
    const [next] = boards[index + 1] ?? boards[0];
    void navigate(`/screen/${next}${search}`, { replace: true });
  }, [due, playing, index, navigate, search]);
  return <BoardView onPlaying={setPlaying} />;
}

const routes = [
  {
    element: (
      <ScreenShell>
        <Outlet />
      </ScreenShell>
    ),
    children: [
      { index: true, element: <Board BoardView={ScreenStandings} index={0} /> },
      ...boards.map(([path, BoardView], index) => ({
        path,
        element: <Board key={path} BoardView={BoardView} index={index} />,
      })),
      {
        path: "*",
        element: (
          <>
            <ScreenTitle title="Projector view unavailable" />
            <Empty>
              <Link className="action" to="/screen/standings">
                Open standings
              </Link>
            </Empty>
          </>
        ),
      },
    ],
  },
];

export default function ScreenRoutes() {
  return useRoutes(routes);
}
