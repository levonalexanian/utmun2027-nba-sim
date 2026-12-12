import {
  useEffect,
  useId,
  useLayoutEffect,
  useRef,
  useState,
  type ReactNode,
  type SubmitEvent,
} from "react";
import {
  Link,
  NavigationType,
  NavLink,
  useLocation,
  useNavigate,
  useNavigationType,
} from "react-router";
import { desktopQuery } from "./media";
import { StatusProvider } from "./status";
import { playerSearchError } from "./player-search";
import type { useTheme } from "./theme";
import "./shell.css";

const links = [
  ["/standings", "Standings"],
  ["/schedule", "Schedule"],
  ["/teams", "Teams"],
  ["/players", "Players"],
  ["/leaders", "Leaders"],
  ["/playoffs", "Playoffs"],
  ["/draft", "Draft"],
  ["/transactions", "Transactions"],
] as const;
const extras = [
  ["/free-agents", "Free agents"],
  ["/popularity", "Popularity"],
] as const;

function Search({
  initial,
  desktop = false,
}: {
  initial: string;
  desktop?: boolean;
}) {
  const navigate = useNavigate();
  const [error, setError] = useState<string>();
  const feedback = useId();
  function submit(event: SubmitEvent<HTMLFormElement>) {
    event.preventDefault();
    const field = new FormData(event.currentTarget).get("q");
    const value = typeof field === "string" ? field.trim() : "";
    const message = playerSearchError(value);
    if (message) {
      setError(message);
      return;
    }
    void navigate(
      value ? `/players?${new URLSearchParams({ q: value })}` : "/players",
    );
  }
  return (
    <form onSubmit={submit} role="search" className="grid min-w-0 gap-2">
      <div className="flex min-w-0 items-center gap-2">
        <input
          className="field"
          type="search"
          name="q"
          aria-label="Search players"
          placeholder="Search players"
          defaultValue={initial}
          aria-invalid={!!error}
          aria-describedby={error ? feedback : undefined}
          onChange={() => {
            setError(undefined);
          }}
        />
        {!desktop && (
          <button className="action" type="submit">
            Search
          </button>
        )}
      </div>
      {error && (
        <span id={feedback} role="alert">
          {error}
        </span>
      )}
    </form>
  );
}

const glyphs = {
  home: <path d="m3 10 9-7 9 7v10H3z M9 20v-7h6v7" />,
  standings: <path d="M5 20v-6m7 6V4m7 16V9" />,
  schedule: <path d="M4 6h16v14H4z M4 10h16 M8 3v5m8-5v5m-8 7h2m4 0h2" />,
  teams: (
    <path d="M12 11a3 3 0 1 0 0-6 3 3 0 0 0 0 6Zm-6 9v-2a6 6 0 0 1 12 0v2M6 12a3 3 0 0 0-3 3m15-3a3 3 0 0 1 3 3" />
  ),
  more: <path d="M5 12h.01M12 12h.01M19 12h.01" strokeWidth="3" />,
};

const mobileLinks = [
  ["/", "Home", "home"],
  ["/standings", "Standings", "standings"],
  ["/schedule", "Schedule", "schedule"],
  ["/teams", "Teams", "teams"],
] as const;

function MobileIcon({ kind }: { kind: keyof typeof glyphs }) {
  return (
    <svg
      aria-hidden="true"
      width="20"
      height="20"
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      strokeWidth="1.6"
      strokeLinecap="round"
      strokeLinejoin="round"
    >
      {glyphs[kind]}
    </svg>
  );
}

export function PublicShell({
  children,
  theme,
}: {
  children: ReactNode;
  theme: ReturnType<typeof useTheme>;
}) {
  useLayoutEffect(() => {
    const strip = document.querySelector(".status-strip");
    if (!strip || typeof ResizeObserver === "undefined") return;
    const root = document.documentElement;
    const observer = new ResizeObserver(() => {
      root.style.setProperty(
        "--strip-height",
        String(strip.getBoundingClientRect().height) + "px",
      );
    });
    observer.observe(strip);
    return () => {
      observer.disconnect();
      root.style.removeProperty("--strip-height");
    };
  }, []);
  const sheet = useRef<HTMLDialogElement>(null);
  const main = useRef<HTMLElement>(null);
  const location = useLocation();
  const navigation = useNavigationType();
  const previousPath = useRef(location.pathname);
  const search = /^\/players\/?$/i.test(location.pathname)
    ? (new URLSearchParams(location.search).get("q") ?? "")
    : "";
  useLayoutEffect(() => {
    const changedPage = previousPath.current !== location.pathname;
    const fromDrawer = sheet.current?.open;
    previousPath.current = location.pathname;
    if (fromDrawer) sheet.current?.close();
    if (!changedPage && !fromDrawer) return;
    if (navigation !== NavigationType.Pop) {
      window.scrollTo(0, 0);
      main.current?.focus({ preventScroll: true });
    }
  }, [location.key, location.pathname, navigation]);
  useEffect(() => {
    const desktop = matchMedia(desktopQuery);
    function closeOnDesktop(event: MediaQueryListEvent) {
      if (event.matches && sheet.current?.open) sheet.current.close();
    }
    desktop.addEventListener("change", closeOnDesktop);
    return () => {
      desktop.removeEventListener("change", closeOnDesktop);
    };
  }, []);
  const close = () => sheet.current?.close();
  const modeLabel = theme.theme === "dark" ? "Light mode" : "Dark mode";

  return (
    <>
      <a href="#main" className="skip-link">
        Skip to content
      </a>
      <StatusProvider>
        <header className="public-header">
          <div className="wrap public-nav">
            <Link className="wordmark display" to="/">
              The League<span aria-hidden="true">.</span>
            </Link>
            <nav className="desktop-nav" aria-label="Main navigation">
              {links.map(([path, label]) => (
                <NavLink key={path} to={path}>
                  {label}
                </NavLink>
              ))}
            </nav>
            <div className="nav-search">
              <Search key={location.key} initial={search} desktop />
            </div>
            <button
              type="button"
              className="theme-button action"
              onClick={theme.toggle}
              aria-label={modeLabel}
              title={modeLabel}
            >
              <span aria-hidden="true" className="text-lg">
                {theme.theme === "dark" ? "☀" : "☾"}
              </span>
            </button>
          </div>
        </header>
        <main
          ref={main}
          id="main"
          className="wrap public-main stack"
          tabIndex={-1}
        >
          {children}
        </main>
        <footer className="wrap public-footer">
          <span>UTMUN 2027 · The NBA</span>
          <nav className="cluster" aria-label="League links">
            {extras.map(([path, label]) => (
              <Link key={path} to={path}>
                {label}
              </Link>
            ))}
            <Link to="/office">League Office</Link>
          </nav>
        </footer>
        <nav className="mobile-nav" aria-label="Main navigation">
          {mobileLinks.map(([path, label, icon]) => (
            <NavLink key={path} to={path} end={path === "/"}>
              <MobileIcon kind={icon} />
              {label}
            </NavLink>
          ))}
          <button
            type="button"
            onClick={() => sheet.current?.showModal()}
            aria-haspopup="dialog"
          >
            <MobileIcon kind="more" />
            More
          </button>
        </nav>
        <dialog ref={sheet} className="more-sheet" aria-labelledby="more-title">
          <div className="wrap stack py-6">
            <div className="flex items-center justify-between">
              <h2 id="more-title" className="text-[32px]">
                League navigation
              </h2>
              <button className="action" type="button" onClick={close}>
                Close
              </button>
            </div>
            <Search key={location.key} initial={search} />
            <nav
              className="grid grid-cols-2 gap-2"
              aria-label="More league pages"
            >
              {[
                ["/", "Home"],
                ...links,
                ...extras,
                ["/office", "League Office"],
              ].map(([path, label]) => (
                <NavLink
                  key={path}
                  end={path === "/"}
                  className="action justify-start"
                  to={path}
                >
                  {label}
                </NavLink>
              ))}
            </nav>
            <button
              className="action justify-start"
              type="button"
              onClick={theme.toggle}
            >
              {modeLabel}
            </button>
          </div>
        </dialog>
      </StatusProvider>
    </>
  );
}
