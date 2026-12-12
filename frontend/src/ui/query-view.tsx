import type { ReactNode } from "react";
import { ErrorPanel, Skeleton } from "./ui";

export function RetryButton({ retry }: { retry: () => void }) {
  return (
    <button type="button" className="action query-retry" onClick={retry}>
      Retry
    </button>
  );
}

export function StaleNotice({
  retry,
  compact = false,
}: {
  retry: () => void;
  compact?: boolean;
}) {
  return (
    <div
      className={
        compact
          ? "status-notice"
          : "stale-notice panel panel-pad mb-4 border-accent"
      }
    >
      <span role="status">
        {compact
          ? "Updates interrupted"
          : "Updates interrupted. Showing the last available data."}
      </span>
      <RetryButton retry={retry} />
    </div>
  );
}

export function QueryView<T>({
  query,
  rows,
  children,
}: {
  query: {
    data?: T | undefined;
    error?: Error;
    retry: () => void;
    stale: boolean;
  };
  rows?: number | undefined;
  children: (data: NoInfer<T>) => ReactNode;
}) {
  if (query.data === undefined) {
    return query.error ? (
      <ErrorPanel error={query.error} retry={query.retry} />
    ) : (
      <Skeleton rows={rows} />
    );
  }
  return (
    <>
      {query.stale && <StaleNotice retry={query.retry} />}
      {children(query.data)}
    </>
  );
}
