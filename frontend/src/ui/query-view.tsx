import type { ReactNode } from "react";
import { ErrorPanel, Skeleton } from "./ui";

export function QueryView<T>({ query, rows, children }: {
  query: { data?: T; error?: Error; retry: () => void; stale: boolean };
  rows?: number;
  children: (data: T) => ReactNode;
}) {
  if (query.data === undefined) {
    return query.error ? <ErrorPanel error={query.error} retry={query.retry} /> : <Skeleton rows={rows} />;
  }
  return <>
    {query.stale && <div className="panel panel-pad mb-4 border-accent" role="status">Updates interrupted. Showing the last available data. <button type="button" className="action ml-2" onClick={query.retry}>Retry</button></div>}
    {children(query.data)}
  </>;
}
