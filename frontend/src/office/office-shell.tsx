import { useCallback, useEffect, useMemo, useRef, useState, type FormEvent, type ReactNode } from "react";
import { Link, NavLink, useLocation, useNavigate } from "react-router";
import { api, fixtureMode } from "../api/client";
import { StatusProvider } from "../ui/status";
import { ErrorPanel } from "../ui/ui";
import { asError, OfficeProvider } from "./context";

const pages = [
  ["", "Dashboard"], ["trades", "Trades"], ["free-agency", "Free Agency"], ["expansion", "Expansion Draft"],
  ["draft", "Draft"], ["simulate", "Simulate"], ["rosters", "Rosters"], ["tactics", "Tactics & Staff"],
  ["settings", "Settings"], ["popularity", "Popularity"], ["audit", "Audit Log"],
];

const tokenStorage = "league-office-access";
const destinations: Record<string, string> = { t: "trades", s: "simulate", d: "draft", a: "audit" };

export function OfficeShell({ children }: { children: ReactNode }) {
  const [token, setToken] = useState(() => sessionStorage.getItem(tokenStorage) ?? "");
  const updateToken = useCallback((value: string) => {
    if (value) sessionStorage.setItem(tokenStorage, value);
    else sessionStorage.removeItem(tokenStorage);
    setToken(value);
  }, []);
  const lock = useCallback(() => updateToken(""), [updateToken]);
  const office = useMemo(() => token ? api.office(token, lock) : null, [token, lock]);
  if (fixtureMode) return <div className="office"><StatusProvider>
    <header className="office-header"><Link to="/office" className="display text-[28px]">League Office</Link></header>
    <main className="office-gate"><section className="panel panel-pad stack">
      <h1 className="text-[40px]">Connect League Office</h1>
      <p className="text-muted">Start the league backend and use HTTP mode to enter office changes.</p>
      <Link className="action w-fit" to="/">View the delegate demo</Link>
    </section></main>
  </StatusProvider></div>;
  const header = <header className="office-header">
      <Link to="/office" className="display text-[28px]">League Office</Link>
      <div className="cluster">
        <Link to="/" className="action">Public site ↗</Link>
        {office && <button type="button" className="action" onClick={lock}>Lock</button>}
      </div>
    </header>;
  return <div className="office"><StatusProvider>
    {office ? <OfficeProvider api={office} header={header}><OfficeLayout>{children}</OfficeLayout></OfficeProvider> :
      <>{header}<TokenGate unlocked={updateToken} /></>}
  </StatusProvider></div>;
}

function TokenGate({ unlocked }: { unlocked: (token: string) => void }) {
  const [error, setError] = useState<Error>();
  const [waiting, setWaiting] = useState(false);
  async function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setWaiting(true);
    setError(undefined);
    const token = String(new FormData(event.currentTarget).get("token") ?? "").trim();
    try {
      await api.office(token).overview();
      unlocked(token);
    } catch (cause) {
      setError(asError(cause));
    } finally {
      setWaiting(false);
    }
  }
  return <main className="office-gate">
    <form className="panel panel-pad stack" onSubmit={submit}>
      <div><h1 className="text-[40px]">Staff access</h1><p className="mt-2 text-muted">Enter the League Office access token.</p></div>
      {error && <ErrorPanel error={error} />}
      <label className="form-label">Access token<input className="field" name="token" type="password" autoComplete="current-password" required /></label>
      <button className="action primary" type="submit" disabled={waiting}>{waiting ? "Checking access…" : "Unlock League Office"}</button>
    </form>
  </main>;
}

function OfficeLayout({ children }: { children: ReactNode }) {
  const [search, setSearch] = useState("");
  const railSearch = useRef<HTMLInputElement>(null);
  const lastG = useRef(0);
  const navigate = useNavigate();
  const { pathname } = useLocation();
  const results = pages.filter(([, title]) => title.toLowerCase().includes(search.toLowerCase()));
  useEffect(() => {
    window.scrollTo(0, 0);
  }, [pathname]);
  useEffect(() => {
    function keyDown(event: KeyboardEvent) {
      if (event.ctrlKey || event.altKey || event.metaKey || event.defaultPrevented ||
        document.querySelector("dialog[open]") ||
        (event.target instanceof HTMLElement && event.target.closest("input, textarea, select, [contenteditable]"))) return;
      if (event.key === "/") {
        const search = document.querySelector<HTMLInputElement>("[data-office-search]");
        event.preventDefault();
        (search ?? railSearch.current)?.focus();
      } else if (event.key.toLowerCase() === "g") {
        lastG.current = Date.now();
      } else {
        const destination = destinations[event.key.toLowerCase()];
        if (destination && Date.now() - lastG.current < 1200) {
          event.preventDefault();
          navigate(`/office/${destination}`);
        }
        lastG.current = 0;
      }
    }
    document.addEventListener("keydown", keyDown);
    return () => document.removeEventListener("keydown", keyDown);
  }, [navigate]);
  return <>
    <a href="#office-main" className="skip-link">Skip to office content</a>
    <div className="office-layout">
      <aside className="office-rail">
        <form role="search" onSubmit={(event) => {
          event.preventDefault();
          if (results[0]) navigate(results[0][0] ? `/office/${results[0][0]}` : "/office");
          setSearch("");
        }}>
          <input ref={railSearch} className="field" type="search" value={search} onChange={(event) => setSearch(event.target.value)} aria-label="Find office tools" placeholder="Find tool  /" />
        </form>
        <nav aria-label="League Office">
          {results.map(([path, name]) => {
            const shortcut = Object.keys(destinations).find((key) => destinations[key] === path);
            return <NavLink onClick={() => setSearch("")} key={path} end={!path} to={path ? `/office/${path}` : "/office"}>
              {name}{shortcut && <kbd className="office-shortcut">G {shortcut.toUpperCase()}</kbd>}
            </NavLink>;
          })}
        </nav>
      </aside>
      <main id="office-main" className="office-main stack" tabIndex={-1}>{children}</main>
    </div>
  </>;
}
