import { useCallback, useEffect, useLayoutEffect, useMemo, useRef, useState, type FormEvent, type ReactNode } from "react";
import { Link, NavLink, useLocation, useNavigate } from "react-router";
import { api, fixtureMode } from "../api/client";
import { ApiError } from "../api/transport";
import { StatusProvider } from "../ui/status";
import { ErrorPanel } from "../ui/ui";
import { asError, OfficeProvider } from "./context";
import { readSession, writeSession } from "./session-storage";

export type OfficePage = { path: string; label: string; shortcut?: string };
const tokenStorage = "league-office-access";
const officePath = (path: string) => path ? `/office/${path}` : "/office";

function OfficeHeader({ live, lock }: { live: boolean; lock?: () => void }) {
  return <header className="office-header">
    <Link to="/office" className="display text-[28px]">League Office</Link>
    {live && <div className="cluster">
      <Link to="/" className="action">Public site ↗</Link>
      {lock && <button type="button" className="action" onClick={lock}>Lock</button>}
    </div>}
  </header>;
}

export function OfficeShell({ children, pages }: { children: ReactNode; pages: readonly OfficePage[] }) {
  const [restoring, setRestoring] = useState(() => !fixtureMode ? readSession(tokenStorage) : null);
  const [session, setSession] = useState<{ token: string }>();
  const [restoreError, setRestoreError] = useState<Error>();
  const active = useRef(session);
  const root = useRef<HTMLDivElement>(null);
  const signedIn = Boolean(session);
  const unlock = useCallback((token: string) => {
    const next = { token };
    active.current = next;
    setSession(next);
    writeSession(tokenStorage, token);
  }, []);
  const lock = useCallback(() => {
    active.current = undefined;
    setSession(undefined);
    setRestoreError(undefined);
    writeSession(tokenStorage, null);
  }, []);
  const office = useMemo(() => session ? api.office(session.token, () => {
    if (active.current === session) lock();
  }) : null, [session, lock]);

  useEffect(() => {
    if (!restoring) return;
    const request = new AbortController();
    void api.office(restoring).overview(request.signal).then(() => {
      if (request.signal.aborted) return;
      unlock(restoring);
      setRestoring(null);
    }, (cause) => {
      if (request.signal.aborted) return;
      setRestoreError(asError(cause));
      if (cause instanceof ApiError && cause.status === 401) writeSession(tokenStorage, null);
      setRestoring(null);
    });
    return () => request.abort();
  }, [restoring, unlock]);

  useLayoutEffect(() => {
    const container = root.current;
    const strip = container?.querySelector(".status-strip");
    const header = container?.querySelector(".office-header");
    if (!container || !strip || !header) return;
    const position = () => {
      const stripHeight = strip.getBoundingClientRect().height;
      container.style.setProperty("--office-strip-height", `${stripHeight}px`);
      container.style.setProperty("--office-top-height", `${stripHeight + header.getBoundingClientRect().height}px`);
    };
    position();
    if (typeof ResizeObserver === "undefined") return;
    const observer = new ResizeObserver(position);
    observer.observe(strip);
    observer.observe(header);
    return () => observer.disconnect();
  }, [signedIn]);

  const header = <OfficeHeader live={!fixtureMode} lock={office ? lock : undefined} />;
  return <div className="office" ref={root}><StatusProvider office>
    {office ? <OfficeProvider api={office} header={header}><OfficeLayout pages={pages}>{children}</OfficeLayout></OfficeProvider> : <>
      <div className="office-top">{header}</div>
      {fixtureMode ? <main className="office-gate"><section className="panel panel-pad stack">
        <h1 className="text-[40px]">Connect League Office</h1>
        <p className="text-muted">Start the league backend and use HTTP mode to enter office changes.</p>
        <Link className="action w-fit" to="/">View the delegate demo</Link>
      </section></main> : restoring ? <main className="office-gate"><p role="status">Checking League Office access…</p></main> :
        <TokenGate unlocked={unlock} initialError={restoreError} />}
    </>}
  </StatusProvider></div>;
}

function TokenGate({ unlocked, initialError }: { unlocked: (token: string) => void; initialError?: Error }) {
  const [error, setError] = useState(initialError);
  const [waiting, setWaiting] = useState(false);
  const pending = useRef<AbortController | null>(null);
  useEffect(() => () => pending.current?.abort(), []);

  async function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    if (pending.current) return;
    const token = String(new FormData(event.currentTarget).get("token") ?? "").trim();
    const request = new AbortController();
    pending.current = request;
    setWaiting(true);
    setError(undefined);
    try {
      await api.office(token).overview(request.signal);
      if (!request.signal.aborted) unlocked(token);
    } catch (cause) {
      if (!request.signal.aborted) setError(asError(cause));
    } finally {
      if (pending.current === request) {
        pending.current = null;
        if (!request.signal.aborted) setWaiting(false);
      }
    }
  }
  return <main className="office-gate">
    <form className="panel panel-pad stack" onSubmit={submit}>
      <div><h1 className="text-[40px]">Staff access</h1><p className="mt-2 text-muted">Enter the League Office access token.</p></div>
      {error && <ErrorPanel error={error} />}
      <label className="form-label">Access token<input className="field" name="token" type="password" autoComplete="current-password" required disabled={waiting} /></label>
      <button className="action primary" type="submit" disabled={waiting}>{waiting ? "Checking access…" : "Unlock League Office"}</button>
    </form>
  </main>;
}

function OfficeLayout({ children, pages }: { children: ReactNode; pages: readonly OfficePage[] }) {
  const [search, setSearch] = useState("");
  const [shortcuts, setShortcuts] = useState(() => readSession("league-office-shortcuts") !== "off");
  const railSearch = useRef<HTMLInputElement>(null);
  const lastG = useRef(0);
  const navigate = useNavigate();
  const { pathname } = useLocation();
  const results = pages.filter(({ label }) => label.toLowerCase().includes(search.trim().toLowerCase()));
  useEffect(() => {
    window.scrollTo(0, 0);
  }, [pathname]);
  useEffect(() => {
    if (!shortcuts) return;
    function keyDown(event: KeyboardEvent) {
      if (event.ctrlKey || event.altKey || event.metaKey || event.defaultPrevented || event.isComposing || event.repeat ||
        document.querySelector("dialog[open]") ||
        (event.target instanceof Element && event.target.closest("input, textarea, select, button, a, summary, [contenteditable], [role], [tabindex]:not(#office-main)"))) {
        lastG.current = 0;
        return;
      }
      if (event.key === "/") {
        const search = document.querySelector<HTMLInputElement>("[data-office-search]");
        event.preventDefault();
        (search ?? railSearch.current)?.focus();
      } else if (event.key.toLowerCase() === "g") {
        lastG.current = Date.now();
      } else {
        const destination = pages.find(({ shortcut }) => shortcut === event.key.toLowerCase());
        if (destination && Date.now() - lastG.current < 1200) {
          event.preventDefault();
          navigate(officePath(destination.path));
        }
        lastG.current = 0;
      }
    }
    document.addEventListener("keydown", keyDown);
    return () => {
      lastG.current = 0;
      document.removeEventListener("keydown", keyDown);
    };
  }, [navigate, pages, shortcuts]);
  return <>
    <a href="#office-main" className="skip-link">Skip to office content</a>
    <div className="office-layout">
      <aside className="office-rail">
        <form role="search" onSubmit={(event) => {
          event.preventDefault();
          if (!results[0]) return;
          navigate(officePath(results[0].path));
          setSearch("");
        }}>
          <input ref={railSearch} className="field" type="search" value={search} onChange={(event) => setSearch(event.target.value)} aria-label="Find office tools" aria-describedby={search.trim() ? "office-search-result" : undefined} placeholder="Find tool" />
          {search.trim() && <p id="office-search-result" className="mt-2 text-sm text-muted" role="status">
            {results[0] ? `Enter opens ${results[0].label}.` : "No matching office tools."}
          </p>}
        </form>
        <nav aria-label="League Office">
          {results.map(({ path, label, shortcut }) => <NavLink onClick={() => setSearch("")} key={path} end={!path} to={officePath(path)}>
            {label}{shortcuts && shortcut && <kbd className="office-shortcut" aria-hidden="true">G {shortcut.toUpperCase()}</kbd>}
          </NavLink>)}
        </nav>
        <label className="cluster min-h-11 text-sm text-muted">
          <input type="checkbox" checked={shortcuts} onChange={(event) => {
            setShortcuts(event.target.checked);
            writeSession("league-office-shortcuts", event.target.checked ? null : "off");
          }} />
          Keyboard shortcuts
        </label>
      </aside>
      <main id="office-main" className="office-main stack" tabIndex={-1}>{children}</main>
    </div>
  </>;
}
