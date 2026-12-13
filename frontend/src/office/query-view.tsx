import type { ReactNode } from "react";
import { QueryView } from "../ui/query-view";
import { ErrorPanel } from "../ui/ui";

export function OfficeQueryView<T>({
  query,
  rows,
  children,
}: {
  query: {
    data?: T | undefined;
    error?: Error;
    retry: () => void;
    stale: boolean;
    refreshing?: boolean;
  };
  rows?: number;
  children: (data: NoInfer<T>) => ReactNode;
}) {
  return (
    <>
      {query.data !== undefined && query.error && (
        <ErrorPanel
          error={
            query.stale
              ? `Updates interrupted. Showing the last available data. ${query.error.message}`
              : query.error
          }
          retry={query.retry}
        />
      )}
      {query.refreshing && !query.error && (
        <p role="status" className="text-muted">
          Refreshing saved changes…
        </p>
      )}
      <QueryView
        query={{ ...query, stale: query.stale && !query.error }}
        rows={rows}
      >
        {children}
      </QueryView>
    </>
  );
}
