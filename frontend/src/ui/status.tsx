import { createContext, useContext, useEffect, type ReactNode } from "react";
import { api, fixtureMode } from "../api/client";
import type { Status } from "../api/types";
import { useQuery } from "../api/use-query";
import { seasonLabel, words } from "./format";

import { projectorPoll, publicPoll } from "./polling";
import { RetryButton, StaleNotice } from "./query-view";

const StatusContext = createContext<{
  status: Status | undefined;
  refresh: () => void;
} | null>(null);

export function useLeagueStatus() {
  const context = useContext(StatusContext);
  if (!context) throw new Error("League status requires a StatusProvider.");
  return context;
}

function keepFocusVisible(event: FocusEvent) {
  const target = event.target;
  if (
    !(target instanceof HTMLElement) ||
    !target.matches(":focus-visible") ||
    !target.closest(
      ".public-main, .public-header, .public-footer, .office-main",
    ) ||
    target.closest("dialog, .trade-verdict")
  )
    return;
  requestAnimationFrame(() => {
    if (document.activeElement !== target) return;
    const header =
      document.querySelector(".office-top") ??
      document.querySelector(".status-strip");
    const footer = document.querySelector(".mobile-nav, .trade-verdict");
    const heading = target
      .closest(".standings-table-shell")
      ?.querySelector("thead th");
    const start =
      (header?.getBoundingClientRect().bottom ?? 0) +
      (heading?.getBoundingClientRect().height ?? 0) +
      4;
    const footerTop = footer?.getBoundingClientRect().top ?? 0;
    const end =
      Math.min(
        window.innerHeight,
        footerTop === 0 ? window.innerHeight : footerTop,
      ) - 4;
    const box = target.getBoundingClientRect();
    if (!box.height || box.height > end - start) return;
    if (box.top < start) window.scrollBy(0, Math.floor(box.top - start));
    else if (box.bottom > end) window.scrollBy(0, Math.ceil(box.bottom - end));
  });
}

export function StatusProvider({
  children,
  projector = false,
  office = false,
}: {
  children: ReactNode;
  projector?: boolean;
  office?: boolean;
}) {
  useEffect(() => {
    if (projector) return;
    document.addEventListener("focusin", keepFocusVisible);
    return () => {
      document.removeEventListener("focusin", keepFocusVisible);
    };
  }, [projector]);
  const query = useQuery(
    "/api/status",
    api.status,
    projector ? projectorPoll : publicPoll,
    projector ? projectorPoll / 2 : publicPoll,
  );
  const publicDay =
    office &&
    (query.data?.phase === "PLAY_IN" || query.data?.phase === "PLAYOFFS");
  return (
    <StatusContext.Provider
      value={{ status: query.data, refresh: query.retry }}
    >
      <div className="status-strip">
        {query.data ? (
          <>
            <span>{seasonLabel(query.data.seasonYear)}</span>
            <span>{words(query.data.phase)}</span>
            <span>
              {publicDay ? "Public day" : "Day"} {query.data.simDay}
            </span>
            <span>Pop {query.data.popularity}</span>
            {query.stale && <StaleNotice compact retry={query.retry} />}
          </>
        ) : query.error ? (
          <div className="status-notice">
            <span role="alert">League status unavailable</span>
            <RetryButton retry={query.retry} />
          </div>
        ) : (
          <span role="status">Loading league status</span>
        )}
        {fixtureMode && <span className="status-demo">Demo</span>}
      </div>
      {children}
    </StatusContext.Provider>
  );
}
