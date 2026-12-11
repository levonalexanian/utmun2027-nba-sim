import { useEffect, useRef, useState, type FormEvent, type ReactNode } from "react";
import { Link, NavLink, useLocation, useNavigate } from "react-router";
import { StatusProvider } from "./status";

const links = [
  ["/standings", "Standings"], ["/schedule", "Schedule"], ["/teams", "Teams"],
  ["/players", "Players"], ["/leaders", "Leaders"], ["/playoffs", "Playoffs"],
  ["/draft", "Draft"], ["/transactions", "Transactions"],
];
const extras = [["/free-agents", "Free agents"], ["/popularity", "Popularity"]];

type Theme = "light" | "dark";
const themeStorageKey = "league-theme";

export function useTheme(publicSurface: boolean) {
  const [theme, setTheme] = useState<Theme>(() => {
    const saved = localStorage.getItem(themeStorageKey);
    return saved === "light" || saved === "dark" ? saved : matchMedia("(prefers-color-scheme: light)").matches ? "light" : "dark";
  });
  useEffect(() => {
    document.documentElement.dataset.theme = publicSurface ? theme : "dark";
  }, [publicSurface, theme]);
  useEffect(() => {
    const system = matchMedia("(prefers-color-scheme: light)");
    const onChange = (event: MediaQueryListEvent) => {
      if (!localStorage.getItem(themeStorageKey)) setTheme(event.matches ? "light" : "dark");
    };
    system.addEventListener("change", onChange);
    return () => system.removeEventListener("change", onChange);
  }, []);
  return {
    theme,
    toggle: () => {
      const next = theme === "dark" ? "light" : "dark";
      localStorage.setItem(themeStorageKey, next);
      setTheme(next);
    },
  };
}

function Search({ onNavigate }: { onNavigate?: () => void }) {
  const navigate = useNavigate();
  function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const value = String(new FormData(event.currentTarget).get("q") ?? "").trim();
    navigate(value ? `/players?${new URLSearchParams({ q: value })}` : "/players");
    onNavigate?.();
  }
  return <form onSubmit={submit} role="search" className="flex min-w-0 items-center gap-2">
    <input className="field" type="search" name="q" aria-label="Search players" placeholder="Search players" />
    <button className="action sm:hidden" type="submit">Search</button>
  </form>;
}

function MobileIcon({ kind }: { kind: string }) {
  const glyphs: Record<string, ReactNode> = {
    Home: <path d="m3 10 9-7 9 7v10H3z M9 20v-7h6v7" />,
    Standings: <path d="M5 20v-6m7 6V4m7 16V9" />,
    Schedule: <path d="M4 6h16v14H4z M4 10h16 M8 3v5m8-5v5m-8 7h2m4 0h2" />,
    Teams: <path d="M12 11a3 3 0 1 0 0-6 3 3 0 0 0 0 6Zm-6 9v-2a6 6 0 0 1 12 0v2M6 12a3 3 0 0 0-3 3m15-3a3 3 0 0 1 3 3" />,
    More: <path d="M5 12h.01M12 12h.01M19 12h.01" strokeWidth="3" />,
  };
  return <svg aria-hidden="true" width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.6" strokeLinecap="round" strokeLinejoin="round">{glyphs[kind]}</svg>;
}

export function PublicShell({ children, theme }: { children: ReactNode; theme: ReturnType<typeof useTheme> }) {
  const sheet = useRef<HTMLDialogElement>(null);
  const location = useLocation();
  useEffect(() => {
    sheet.current?.close();
    window.scrollTo(0, 0);
  }, [location.pathname]);
  useEffect(() => {
    const desktop = matchMedia("(min-width: 1024px)");
    function closeOnDesktop(event: MediaQueryListEvent) {
      if (event.matches) sheet.current?.close();
    }
    desktop.addEventListener("change", closeOnDesktop);
    return () => desktop.removeEventListener("change", closeOnDesktop);
  }, []);
  const close = () => sheet.current?.close();
  const modeLabel = theme.theme === "dark" ? "Light mode" : "Dark mode";

  return <>
    <a href="#main" className="skip-link">Skip to content</a>
    <StatusProvider>
      <header className="public-header">
        <div className="wrap public-nav">
          <Link className="wordmark display" to="/">The League<span aria-hidden="true">.</span></Link>
          <nav className="desktop-nav" aria-label="Main navigation">{links.map(([path, label]) =>
            <NavLink key={path} to={path}>{label}</NavLink>)}</nav>
          <div className="nav-search"><Search /></div>
          <button type="button" className="theme-button action" onClick={theme.toggle} aria-label={modeLabel} title={modeLabel}>
            <span aria-hidden="true" className="text-lg">{theme.theme === "dark" ? "☀" : "☾"}</span>
          </button>
        </div>
      </header>
      <main id="main" className="wrap public-main stack" tabIndex={-1}>{children}</main>
      <footer className="wrap public-footer">
        <span>UTMUN 2027 · The NBA</span>
        <nav className="cluster" aria-label="League links">
          {extras.map(([path, label]) => <Link key={path} to={path}>{label}</Link>)}
          <Link to="/office">League Office</Link>
        </nav>
      </footer>
      <nav className="mobile-nav" aria-label="Main navigation">
        {[["/", "Home"], ...links.slice(0, 3)].map(([path, label]) =>
          <NavLink key={path} to={path} end={path === "/"}><MobileIcon kind={label} />{label}</NavLink>)}
        <button type="button" onClick={() => sheet.current?.showModal()} aria-haspopup="dialog"><MobileIcon kind="More" />More</button>
      </nav>
      <dialog ref={sheet} className="more-sheet" aria-labelledby="more-title">
        <div className="wrap stack py-6">
          <div className="flex items-center justify-between">
            <h2 id="more-title" className="text-[32px]">League navigation</h2>
            <button className="action" type="button" onClick={close}>Close</button>
          </div>
          <Search onNavigate={close} />
          <nav className="grid grid-cols-2 gap-2" aria-label="More league pages">
            {[["/", "Home"], ...links, ...extras, ["/office", "League Office"]].map(([path, label]) =>
              <NavLink key={path} end={path === "/"} className="action justify-start" to={path} onClick={close}>{label}</NavLink>)}
          </nav>
          <button className="action justify-start" type="button" onClick={theme.toggle}>{modeLabel}</button>
        </div>
      </dialog>
    </StatusProvider>
  </>;
}
