import { createContext, useContext, type ReactNode } from "react";
import { api, fixtureMode } from "../api/client";
import type { Status } from "../api/types";
import { useQuery } from "../api/use-query";
import { seasonLabel, words } from "./format";

import { projectorPoll, publicPoll } from "./polling";
import { RetryButton, StaleNotice } from "./query-view";

const StatusContext = createContext<{ status?: Status; refresh: () => void } | null>(null);

export function useLeagueStatus() {
  const context = useContext(StatusContext);
  if (!context) throw new Error("League status requires a StatusProvider.");
  return context;
}

export function StatusProvider({ children, projector = false, office = false }: { children: ReactNode; projector?: boolean; office?: boolean }) {
  const query = useQuery("/api/status", api.status, projector ? projectorPoll : publicPoll, projector ? projectorPoll / 2 : publicPoll);
  const publicDay = office && (query.data?.phase === "PLAY_IN" || query.data?.phase === "PLAYOFFS");
  return <StatusContext.Provider value={{ status: query.data, refresh: query.retry }}>
    <div className="status-strip">
      {query.data ? <>
        <span>{seasonLabel(query.data.seasonYear)}</span>
        <span>{words(query.data.phase)}</span>
        <span>{publicDay ? "Public day" : "Day"} {query.data.simDay}</span>
        <span>Pop {query.data.popularity}</span>
        {query.stale && <StaleNotice compact retry={query.retry} />}
      </> : query.error ? <div className="status-notice">
        <span role="alert">League status unavailable</span><RetryButton retry={query.retry} />
      </div> : <span role="status">Loading league status</span>}
      {fixtureMode && <span className="status-demo">Demo</span>}
    </div>
    {children}
  </StatusContext.Provider>;
}
