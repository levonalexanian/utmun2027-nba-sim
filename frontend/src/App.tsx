import { Component, lazy, Suspense, type ReactNode } from "react";
import {
  Link,
  matchRoutes,
  Outlet,
  useLocation,
  useRoutes,
  type RouteObject,
} from "react-router";
import { PublicShell } from "./ui/shell";
import { useTheme } from "./ui/theme";
import { PageTitle, Skeleton } from "./ui/ui";

const competitions = () => import("./public/competition");
const people = () => import("./public/people");
const league = () => import("./public/league");

const Home = lazy(() =>
  league().then(({ HomePage }) => ({ default: HomePage })),
);
const Standings = lazy(() =>
  competitions().then(({ StandingsPage }) => ({ default: StandingsPage })),
);
const Schedule = lazy(() =>
  competitions().then(({ SchedulePage }) => ({ default: SchedulePage })),
);
const Game = lazy(() =>
  competitions().then(({ GamePage }) => ({ default: GamePage })),
);
const Teams = lazy(() =>
  people().then(({ TeamsPage }) => ({ default: TeamsPage })),
);
const Team = lazy(() =>
  people().then(({ TeamPage }) => ({ default: TeamPage })),
);
const Players = lazy(() =>
  people().then(({ PlayersPage }) => ({ default: PlayersPage })),
);
const Player = lazy(() =>
  people().then(({ PlayerPage }) => ({ default: PlayerPage })),
);
const Leaders = lazy(() =>
  league().then(({ LeadersPage }) => ({ default: LeadersPage })),
);
const Playoffs = lazy(() =>
  import("./public/playoffs").then(({ PlayoffsPage }) => ({
    default: PlayoffsPage,
  })),
);
const Draft = lazy(() =>
  import("./public/draft").then(({ DraftPage }) => ({ default: DraftPage })),
);
const Transactions = lazy(() =>
  league().then(({ TransactionsPage }) => ({ default: TransactionsPage })),
);
const FreeAgents = lazy(() =>
  league().then(({ FreeAgentsPage }) => ({ default: FreeAgentsPage })),
);
const Popularity = lazy(() =>
  league().then(({ PopularityPage }) => ({ default: PopularityPage })),
);

const Office = lazy(async () => {
  const [office] = await Promise.all([
    import("./office/routes"),
    import("./office/office.css"),
  ]);
  return office;
});
const Screen = lazy(() => import("./screen/routes"));

interface BoundaryProps {
  title: string;
  route: string;
  children: ReactNode;
}
interface BoundaryState {
  failed: boolean;
  route: string;
}

class PageBoundary extends Component<BoundaryProps, BoundaryState> {
  state = { failed: false, route: this.props.route };

  static getDerivedStateFromProps(
    { route }: BoundaryProps,
    state: BoundaryState,
  ) {
    return route === state.route ? null : { failed: false, route };
  }

  static getDerivedStateFromError() {
    return { failed: true };
  }

  render() {
    if (!this.state.failed) return this.props.children;
    return (
      <section role="alert" className="stack">
        <PageTitle
          title={`${this.props.title} unavailable`}
          detail="The page could not be loaded."
        />
        <button
          type="button"
          className="action w-fit"
          onClick={() => {
            window.location.reload();
          }}
        >
          Reload page
        </button>
      </section>
    );
  }
}

function LoadPage({ title, children }: { title: string; children: ReactNode }) {
  const { pathname, search } = useLocation();
  return (
    <PageBoundary title={title} route={pathname + search}>
      <Suspense fallback={<Skeleton />}>{children}</Suspense>
    </PageBoundary>
  );
}

const surfaceRoutes = [
  { id: "office", path: "office/*" },
  { id: "screen", path: "screen/*" },
];

export function isPublicSurface(pathname: string) {
  return matchRoutes(surfaceRoutes, pathname) === null;
}

export default function App() {
  const { pathname } = useLocation();
  const theme = useTheme(isPublicSurface(pathname));
  const routes: RouteObject[] = [
    {
      ...surfaceRoutes[0],
      element: (
        <LoadPage title="League Office">
          <Office />
        </LoadPage>
      ),
    },
    {
      ...surfaceRoutes[1],
      element: (
        <LoadPage title="Projector">
          <Screen />
        </LoadPage>
      ),
    },
    {
      element: (
        <PublicShell theme={theme}>
          <LoadPage title="Page">
            <Outlet />
          </LoadPage>
        </PublicShell>
      ),
      children: [
        { index: true, element: <Home /> },
        { path: "standings", element: <Standings /> },
        { path: "schedule", element: <Schedule /> },
        { path: "games/:id", element: <Game /> },
        { path: "teams", element: <Teams /> },
        { path: "teams/:abbr", element: <Team /> },
        { path: "players", element: <Players /> },
        { path: "players/:slug", element: <Player /> },
        { path: "leaders", element: <Leaders /> },
        { path: "playoffs", element: <Playoffs /> },
        { path: "draft", element: <Draft /> },
        { path: "free-agents", element: <FreeAgents /> },
        { path: "transactions", element: <Transactions /> },
        { path: "popularity", element: <Popularity /> },
        {
          path: "*",
          element: (
            <>
              <PageTitle
                title="Page unavailable"
                detail="Check the URL or return to the league home page."
              />
              <Link className="action w-fit" to="/">
                League home
              </Link>
            </>
          ),
        },
      ],
    },
  ];
  return useRoutes(routes);
}
