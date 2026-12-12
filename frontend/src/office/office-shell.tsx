import {
  createContext,
  useContext,
  useCallback,
  useEffect,
  useLayoutEffect,
  useRef,
  useState,
  type ReactNode,
  type SubmitEvent,
} from "react";
import { Link, NavLink, useLocation, useNavigate } from "react-router";
import { api, fixtureMode, type OfficeApi } from "../api/client";
import type { Overview } from "../api/types";
import { StatusProvider } from "../ui/status";
import { ErrorPanel, usePageTitle } from "../ui/ui";
import { asError, OfficeProvider, useOffice, useOfficeQuery } from "./context";
import { readSession, writeSession } from "./session-storage";

export interface OfficePage {
  path: string;
  label: string;
  shortcut?: string;
}
interface OfficeSession {
  api: OfficeApi;
  controller: AbortController;
  overview: Overview;
}
const tokenStorage = "league-office-access";
const officePath = (path: string) => (path ? `/office/${path}` : "/office");

function OfficeHeader({
  live,
  lock,
}: {
  live: boolean;
  lock: (() => boolean) | undefined;
}) {
  const navigate = useNavigate();
  return (
    <header className="office-header">
      <Link to="/office" className="display text-[28px]">
        League Office
      </Link>
      {live && (
        <div className="cluster">
          <Link to="/" target="_blank" rel="noopener" className="action">
            Public site ↗
          </Link>
          {lock && (
            <button
              type="button"
              className="action"
              onClick={() => {
                if (lock()) void navigate("/");
              }}
            >
              Lock and open public site
            </button>
          )}
          {lock && (
            <button type="button" className="action" onClick={lock}>
              Lock
            </button>
          )}
        </div>
      )}
    </header>
  );
}

export function OfficeShell({
  children,
  pages,
}: {
  children: ReactNode;
  pages: readonly OfficePage[];
}) {
  const [restoring, setRestoring] = useState(() =>
    !fixtureMode ? readSession(tokenStorage) : null,
  );
  const [session, setSession] = useState<OfficeSession>();
  const [restoreError, setRestoreError] = useState<Error>();
  const [unsafeStorage, setUnsafeStorage] = useState(false);
  const active = useRef<OfficeSession>(undefined);
  const root = useRef<HTMLDivElement>(null);
  const signedIn = Boolean(session);
  const lock = useCallback(() => {
    active.current?.controller.abort();
    active.current = undefined;
    setSession(undefined);
    setRestoreError(undefined);
    const cleared = writeSession(tokenStorage, null);
    setUnsafeStorage(!cleared);
    return cleared;
  }, []);
  const unlock = useCallback(
    (token: string, overview: Overview) => {
      const controller = new AbortController();
      const next: OfficeSession = {
        controller,
        overview,
        api: api.office(
          token,
          () => {
            if (active.current === next) lock();
          },
          controller.signal,
        ),
      };
      active.current = next;
      setSession(next);
      writeSession(tokenStorage, token);
    },
    [lock],
  );
  useLayoutEffect(() => () => active.current?.controller.abort(), []);

  useEffect(() => {
    if (!restoring) return;
    const request = new AbortController();
    void api
      .office(restoring)
      .overview(request.signal)
      .then(
        (overview) => {
          if (request.signal.aborted) return;
          unlock(restoring, overview);
          setRestoring(null);
        },
        (cause: unknown) => {
          if (request.signal.aborted) return;
          setRestoreError(asError(cause));
          setUnsafeStorage(!writeSession(tokenStorage, null));
          setRestoring(null);
        },
      );
    return () => {
      request.abort();
    };
  }, [restoring, unlock]);

  useLayoutEffect(() => {
    const container = root.current;
    const strip = container?.querySelector(".status-strip");
    const header = container?.querySelector(".office-top");
    if (!container || !strip || !header) return;
    const reveal = () => {
      const field = document.activeElement;
      if (
        !(field instanceof HTMLElement) ||
        !field.matches(":focus-visible") ||
        !field.closest(".office-main, .office-rail")
      )
        return;
      const top = header.getBoundingClientRect().bottom + 6;
      const bounds = field.getBoundingClientRect();
      const verdict = field
        .closest(".office-main")
        ?.querySelector(".trade-verdict");
      const verdictTop =
        verdict && !verdict.contains(field)
          ? verdict.getBoundingClientRect().top
          : window.innerHeight;
      const bottom = Math.min(window.innerHeight, verdictTop) - 6;
      if (bounds.height > bottom - top) return;
      if (bounds.top < top) window.scrollBy(0, bounds.top - top);
      else if (bounds.bottom > bottom)
        window.scrollBy(0, bounds.bottom - bottom);
    };
    const position = () => {
      const stripHeight = strip.getBoundingClientRect().height;
      container.style.setProperty(
        "--office-strip-height",
        `${String(stripHeight)}px`,
      );
      container.style.setProperty(
        "--office-top-height",
        `${String(stripHeight + header.getBoundingClientRect().height)}px`,
      );
      reveal();
    };
    position();
    if (typeof ResizeObserver === "undefined") return;
    const observer = new ResizeObserver(position);
    observer.observe(strip);
    observer.observe(header);
    container.addEventListener("focusin", reveal);
    return () => {
      observer.disconnect();
      container.removeEventListener("focusin", reveal);
    };
  }, [signedIn]);

  const header = (
    <OfficeHeader live={!fixtureMode} lock={session ? lock : undefined} />
  );
  return (
    <div className="office" ref={root}>
      <StatusProvider office>
        {session ? (
          <OfficeProvider api={session.api} header={header}>
            <OfficeLayout pages={pages} initial={session.overview}>
              {children}
            </OfficeLayout>
          </OfficeProvider>
        ) : (
          <>
            <GateTitle restoring={Boolean(restoring)} />
            <div className="office-top">{header}</div>
            {fixtureMode ? (
              <main className="office-gate">
                <section className="panel panel-pad stack">
                  <h1 className="text-[40px]">Connect League Office</h1>
                  <p className="text-muted">
                    Start the league backend and use HTTP mode to enter office
                    changes.
                  </p>
                  <Link className="action w-fit" to="/">
                    View the delegate demo
                  </Link>
                </section>
              </main>
            ) : restoring ? (
              <main className="office-gate">
                <p role="status">Checking League Office access…</p>
              </main>
            ) : (
              <TokenGate
                unlocked={unlock}
                initialError={restoreError}
                unsafeStorage={unsafeStorage}
              />
            )}
          </>
        )}
      </StatusProvider>
    </div>
  );
}

function GateTitle({ restoring }: { restoring: boolean }) {
  usePageTitle(
    fixtureMode
      ? "Connect League Office"
      : restoring
        ? "Checking League Office access"
        : "Staff access",
  );
  return null;
}

function TokenGate({
  unlocked,
  initialError,
  unsafeStorage,
}: {
  unlocked: (token: string, overview: Overview) => void;
  initialError: Error | undefined;
  unsafeStorage: boolean;
}) {
  const [error, setError] = useState(initialError);
  const [waiting, setWaiting] = useState(false);
  const input = useRef<HTMLInputElement>(null);
  useEffect(() => {
    if (!waiting) input.current?.focus();
  }, [waiting]);
  const pending = useRef<AbortController | null>(null);
  useEffect(() => () => pending.current?.abort(), []);

  async function submit(event: SubmitEvent<HTMLFormElement>) {
    event.preventDefault();
    if (pending.current) return;
    const value = new FormData(event.currentTarget).get("token");
    const token = typeof value === "string" ? value.trim() : "";
    const request = new AbortController();
    pending.current = request;
    setWaiting(true);
    setError(undefined);
    try {
      const overview = await api.office(token).overview(request.signal);
      if (!request.signal.aborted) unlocked(token, overview);
    } catch (cause) {
      if (!request.signal.aborted) setError(asError(cause));
    } finally {
      if (pending.current === request) {
        pending.current = null;
        if (!request.signal.aborted) setWaiting(false);
      }
    }
  }
  return (
    <main className="office-gate">
      <form
        className="panel panel-pad stack"
        onSubmit={(event) => {
          void submit(event);
        }}
      >
        <div>
          <h1 className="text-[40px]">Staff access</h1>
          <p className="mt-2 text-muted">
            Enter the League Office access token.
          </p>
        </div>
        {unsafeStorage && (
          <ErrorPanel error="Could not verify removal of saved access. Close this tab or clear site storage before handing over this device." />
        )}
        {error && <ErrorPanel error={error} />}
        <label className="form-label">
          Access token
          <input
            className="field"
            ref={input}
            name="token"
            type="password"
            autoComplete="current-password"
            required
            disabled={waiting}
          />
        </label>
        <button className="action primary" type="submit" disabled={waiting}>
          {waiting ? "Checking access…" : "Unlock League Office"}
        </button>
      </form>
    </main>
  );
}

export const OfficeShortcuts = createContext(false);

export function ignoreShortcut(event: KeyboardEvent) {
  return (
    event.ctrlKey ||
    event.altKey ||
    event.metaKey ||
    event.defaultPrevented ||
    event.isComposing ||
    event.repeat ||
    document.querySelector("dialog[open]") !== null ||
    (event.target instanceof Element &&
      event.target.closest(
        "input, textarea, select, button, a, summary, [contenteditable], [role], [tabindex]:not(#office-main)",
      ) !== null)
  );
}

const OverviewContext = createContext<ReturnType<
  typeof useOfficeQuery<Overview>
> | null>(null);

export function useOverview() {
  const overview = useContext(OverviewContext);
  if (!overview) throw new Error("League overview is unavailable.");
  return overview;
}

function OfficeLayout({
  children,
  pages,
  initial,
}: {
  children: ReactNode;
  pages: readonly OfficePage[];
  initial: Overview;
}) {
  const { api } = useOffice();
  const seed = useRef<Overview | null>(initial);
  const overview = useOfficeQuery(
    "overview",
    async (signal) => {
      const first = seed.current;
      seed.current = null;
      return first ?? api.overview(signal);
    },
    15_000,
    "overview",
  );
  const [search, setSearch] = useState("");
  const [shortcuts, setShortcuts] = useState(
    () => readSession("league-office-shortcuts") !== "off",
  );
  const railSearch = useRef<HTMLInputElement>(null);
  const lastG = useRef(0);
  const navigate = useNavigate();
  const { pathname } = useLocation();
  const results = pages.filter(({ label }) =>
    label.toLowerCase().includes(search.trim().toLowerCase()),
  );
  useLayoutEffect(() => {
    const main = document.getElementById("office-main");
    main?.focus({ preventScroll: true });
    if (window.innerWidth < 640 && typeof main?.scrollIntoView === "function")
      main.scrollIntoView();
    else window.scrollTo(0, 0);
    lastG.current = 0;
  }, [pathname]);
  useEffect(() => {
    if (!shortcuts) return;
    function keyDown(event: KeyboardEvent) {
      if (ignoreShortcut(event)) {
        lastG.current = 0;
        return;
      }
      if (event.key === "/") {
        const search = document.querySelector<HTMLInputElement>(
          "[data-office-search]",
        );
        event.preventDefault();
        (search ?? railSearch.current)?.focus();
      } else if (event.key.toLowerCase() === "g") {
        lastG.current = Date.now();
      } else {
        const destination = pages.find(
          ({ shortcut }) => shortcut === event.key.toLowerCase(),
        );
        if (destination && Date.now() - lastG.current < 1200) {
          event.preventDefault();
          void navigate(officePath(destination.path));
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
  return (
    <>
      <a href="#office-main" className="skip-link">
        Skip to office content
      </a>
      <div className="office-layout">
        <aside className="office-rail">
          <form
            role="search"
            onSubmit={(event) => {
              event.preventDefault();
              if (!results[0]) return;
              void navigate(officePath(results[0].path));
              setSearch("");
            }}
          >
            <input
              ref={railSearch}
              className="field"
              type="search"
              value={search}
              onChange={(event) => {
                setSearch(event.target.value);
              }}
              aria-label="Find office tools"
              aria-describedby={
                search.trim() ? "office-search-result" : undefined
              }
              placeholder="Find tool"
            />
            {search.trim() && (
              <p
                id="office-search-result"
                className="mt-2 text-sm text-muted"
                role="status"
              >
                {results[0]
                  ? `Enter opens ${results[0].label}.`
                  : "No matching office tools."}
              </p>
            )}
          </form>
          <nav aria-label="League Office">
            {results.map(({ path, label, shortcut }) => (
              <NavLink
                onClick={() => {
                  setSearch("");
                }}
                key={path}
                end={!path}
                to={officePath(path)}
              >
                {label}
                {shortcuts && shortcut && (
                  <kbd className="office-shortcut" aria-hidden="true">
                    G {shortcut.toUpperCase()}
                  </kbd>
                )}
              </NavLink>
            ))}
          </nav>
          <label className="cluster min-h-11 text-sm text-muted">
            <input
              type="checkbox"
              checked={shortcuts}
              onChange={(event) => {
                setShortcuts(event.target.checked);
                writeSession(
                  "league-office-shortcuts",
                  event.target.checked ? null : "off",
                );
              }}
            />
            Keyboard shortcuts
          </label>
        </aside>
        <main id="office-main" className="office-main stack" tabIndex={-1}>
          <OverviewContext.Provider value={overview}>
            <OfficeShortcuts.Provider value={shortcuts}>
              {children}
            </OfficeShortcuts.Provider>
          </OverviewContext.Provider>
        </main>
      </div>
    </>
  );
}
