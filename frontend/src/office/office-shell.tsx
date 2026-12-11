import { useEffect, useMemo, useRef, useState, type FormEvent, type ReactNode } from "react";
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

export function OfficeShell({ children }: { children: ReactNode }) {
  const [token, setToken] = useState("");
  const office = useMemo(() => token ? api.office(token) : null, [token]);
  return <div className="office"><StatusProvider>
    <header className="office-header">
      <Link to="/office" className="display text-[28px]">League Office</Link>
      <div className="cluster">
        <Link to="/" className="action">Public site ↗</Link>
        {office && <button type="button" className="action" onClick={() => setToken("")}>Lock</button>}
      </div>
    </header>
    {office ? <OfficeProvider api={office}><OfficeLayout>{children}</OfficeLayout></OfficeProvider> : <TokenGate unlocked={setToken} />}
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
      {fixtureMode && <p className="text-muted text-sm">Demo access token <code>dev</code></p>}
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
      } else if (event.key.toLowerCase() === "t" && Date.now() - lastG.current < 1200) {
        lastG.current = 0;
        navigate("/office/trades");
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
          {results.map(([path, name]) => <NavLink onClick={() => setSearch("")} key={path} end={!path} to={path ? `/office/${path}` : "/office"}>{name}</NavLink>)}
        </nav>
      </aside>
      <main id="office-main" className="office-main stack" tabIndex={-1}>{children}</main>
    </div>
  </>;
}
