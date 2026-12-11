import { createContext, useContext, type ReactNode } from "react";
import { api, fixtureMode } from "../api/client";
import type { Status } from "../api/types";
import { useQuery } from "../api/use-query";
import { seasonLabel, words } from "./format";

const StatusContext = createContext<{ status?: Status; refresh: () => void }>({ refresh: () => {} });

export function useLeagueStatus() {
  return useContext(StatusContext);
}

export function StatusProvider({ children, projector = false }: { children: ReactNode; projector?: boolean }) {
  const query = useQuery("/api/status", api.status, projector ? 5000 : 15_000);
  return <StatusContext.Provider value={{ status: query.data, refresh: query.retry }}>
    <div className="status-strip">
      {query.data ? <>
        <span>{seasonLabel(query.data.seasonYear)}</span>
        <span>{words(query.data.phase)}</span>
        <span>Day {query.data.simDay}</span>
        <span>Pop {query.data.popularity}</span>
      </> : <span>{query.error ? "League status unavailable" : "Loading league status"}</span>}
      {query.stale && <span className="text-accent" role="status">Updates interrupted</span>}
      {query.error && !query.data && <button className="text-accent underline" type="button" onClick={query.retry}>Retry</button>}
      {fixtureMode && <span className="status-demo">Demo</span>}
    </div>
    {children}
  </StatusContext.Provider>;
}
