import {
  useEffect,
  useRef,
  useState,
  type CSSProperties,
  type KeyboardEvent,
  type ReactNode,
  type Ref,
} from "react";
import { teamColor } from "../teams";

export function TeamChip({
  abbr,
  size = 28,
}: {
  abbr?: string | null | undefined;
  size?: 20 | 28 | 40 | 160;
}) {
  const color = teamColor(abbr);
  return (
    <span
      className="team-chip display"
      style={
        {
          "--chip-base-size": `${String(size)}px`,
          "--team-primary": color?.primary,
          "--team-on": color?.onPrimary,
        } as CSSProperties
      }
    >
      {abbr?.length ? abbr : "TBD"}
    </span>
  );
}

export function usePageTitle(title: string) {
  useEffect(() => {
    document.title = title + " · The League";
  }, [title]);
}

export function PageTitle({
  title,
  detail,
  actions,
}: {
  title: string;
  detail?: string | undefined;
  actions?: ReactNode;
}) {
  usePageTitle(title);
  return (
    <header className="flex flex-wrap items-end justify-between gap-4">
      <div>
        <h1 className="text-[40px] sm:text-[48px]">{title}</h1>
        {detail && <p className="mt-2 text-muted">{detail}</p>}
      </div>
      {actions}
    </header>
  );
}

export function Panel({
  title,
  actions,
  children,
  className = "",
}: {
  title?: string;
  actions?: ReactNode;
  children: ReactNode;
  className?: string;
}) {
  return (
    <section className={`panel min-w-0 ${className}`}>
      {(Boolean(title) || Boolean(actions)) && (
        <div className="flex min-h-13 flex-wrap items-center justify-between gap-2 border-b border-line px-4 py-3 sm:px-5">
          {title && <h2 className="text-[24px]">{title}</h2>}
          {actions}
        </div>
      )}
      {children}
    </section>
  );
}

export function Empty({ children }: { children: ReactNode }) {
  return <p className="panel-pad text-muted">{children}</p>;
}

export function ErrorPanel({
  error,
  retry,
}: {
  error: Error | string;
  retry?: () => void;
}) {
  return (
    <div className="panel panel-pad border-loss" role="alert">
      <p>{typeof error === "string" ? error : error.message}</p>
      {retry && (
        <button type="button" className="action mt-3" onClick={retry}>
          Retry
        </button>
      )}
    </div>
  );
}

export function Skeleton({ rows = 5 }: { rows?: number | undefined }) {
  return (
    <div className="grid gap-1" role="status">
      <span className="sr-only">Loading</span>
      {Array.from({ length: rows }, (_, index) => (
        <div key={index} className="skeleton" aria-hidden="true" />
      ))}
    </div>
  );
}

export interface TableColumn<Row> {
  id: string;
  label: string;
  cell: (row: Row) => ReactNode;
  sort?: (row: Row) => string | number | null;
  pinned?: boolean;
  rowHeader?: boolean;
  numeric?: boolean;
}

export function ScrollRegion({
  label,
  className,
  ref,
  children,
}: {
  label: string;
  className: string;
  ref?: Ref<HTMLDivElement>;
  children: ReactNode;
}) {
  return (
    <div
      ref={ref}
      className={className}
      role="region"
      aria-label={label}
      // eslint-disable-next-line jsx-a11y/no-noninteractive-tabindex -- Keyboard users need to focus the scrolling surface to scroll it.
      tabIndex={0}
    >
      {children}
    </div>
  );
}

function watchTableScroll(region: HTMLDivElement | null) {
  if (!region) return;
  const keepFocusedColumnVisible = (event: FocusEvent) => {
    const target = event.target;
    if (
      !(target instanceof Element) ||
      target === region ||
      target.closest(".pinned")
    )
      return;
    const pinned = region.querySelector("thead .pinned");
    if (!pinned) return;
    const left = pinned.getBoundingClientRect().right;
    const right = region.getBoundingClientRect().left + region.clientWidth;
    const bounds = target.getBoundingClientRect();
    if (bounds.left < left) region.scrollLeft -= Math.ceil(left - bounds.left);
    else if (bounds.right > right)
      region.scrollLeft += Math.ceil(bounds.right - right);
  };
  region.addEventListener("focusin", keepFocusedColumnVisible);
  const update = () => {
    region.style.setProperty(
      "--table-top",
      String(region.getBoundingClientRect().top) + "px",
    );
  };
  if (region.closest(".standings-table-shell")) {
    update();
    window.addEventListener("scroll", update, { passive: true });
    window.addEventListener("resize", update);
  }
  return () => {
    region.removeEventListener("focusin", keepFocusedColumnVisible);
    window.removeEventListener("scroll", update);
    window.removeEventListener("resize", update);
  };
}

export function DataTable<Row>({
  caption,
  columns,
  rows,
  rowKey,
  rowClass,
}: {
  caption: string;
  columns: TableColumn<Row>[];
  rows: Row[];
  rowKey: (row: Row) => string | number;
  rowClass?: ((row: Row) => string | undefined) | undefined;
}) {
  const [sort, setSort] = useState<{ id: string; descending: boolean }>();
  const active = columns.find((column) => column.id === sort?.id);
  const sortValue = active?.sort;
  const sorted = sortValue
    ? [...rows].sort((a, b) => {
        const left = sortValue(a);
        const right = sortValue(b);
        if (left == null || right == null)
          return Number(left == null) - Number(right == null);
        const comparison =
          typeof left === "number" && typeof right === "number"
            ? left - right
            : String(left).localeCompare(String(right));
        return sort?.descending ? -comparison : comparison;
      })
    : rows;
  return (
    <ScrollRegion
      ref={watchTableScroll}
      className="table-scroll table-scroll-long"
      label={caption}
    >
      <table className="stats-table">
        <caption className="sr-only">{caption}</caption>
        <thead>
          <tr>
            {columns.map((column) => {
              const selected = sort?.id === column.id;
              return (
                <th
                  key={column.id}
                  scope="col"
                  className={`${column.pinned ? "pinned" : ""} ${column.numeric ? "number" : ""}`}
                  aria-sort={
                    selected
                      ? sort.descending
                        ? "descending"
                        : "ascending"
                      : undefined
                  }
                >
                  {column.sort ? (
                    <button
                      type="button"
                      onClick={() => {
                        setSort({
                          id: column.id,
                          descending: selected
                            ? !sort.descending
                            : Boolean(column.numeric),
                        });
                      }}
                    >
                      {column.label}{" "}
                      <span aria-hidden="true">
                        {selected ? (sort.descending ? "▾" : "▴") : "▿"}
                      </span>
                    </button>
                  ) : (
                    column.label
                  )}
                </th>
              );
            })}
          </tr>
        </thead>
        <tbody>
          {sorted.map((row) => (
            <tr key={rowKey(row)} className={rowClass?.(row)}>
              {columns.map((column) => {
                const className = `${column.pinned ? "pinned" : ""} ${column.numeric ? "number" : ""}`;
                return (column.rowHeader ?? column.pinned) ? (
                  <th key={column.id} className={className} scope="row">
                    {column.cell(row)}
                  </th>
                ) : (
                  <td key={column.id} className={className}>
                    {column.cell(row)}
                  </td>
                );
              })}
            </tr>
          ))}
        </tbody>
      </table>
    </ScrollRegion>
  );
}

export function Tabs({
  id,
  label,
  options,
  selected,
  select,
  className,
}: {
  id: string;
  label: string;
  options: readonly (readonly [string, string])[];
  selected: string;
  select: (key: string) => void;
  className?: string;
}) {
  const tabs = useRef<HTMLDivElement>(null);
  function onKeyDown(event: KeyboardEvent<HTMLButtonElement>) {
    const index = options.findIndex(([key]) => key === selected);
    const last = options.length - 1;
    let next: number;
    switch (event.key) {
      case "Home":
        next = 0;
        break;
      case "End":
        next = last;
        break;
      case "ArrowLeft":
        next = index > 0 ? index - 1 : last;
        break;
      case "ArrowRight":
        next = index === last ? 0 : index + 1;
        break;
      default:
        return;
    }
    const key = options[next]?.[0];
    if (!key) return;
    event.preventDefault();
    select(key);
    tabs.current?.querySelectorAll("button")[next]?.focus();
  }
  return (
    <div ref={tabs} role="tablist" aria-label={label} className={className}>
      {options.map(([key, text]) => (
        <button
          className="action"
          type="button"
          key={key}
          role="tab"
          id={`${id}-tab-${key}`}
          aria-controls={`${id}-panel-${key}`}
          aria-selected={key === selected}
          tabIndex={key === selected ? 0 : -1}
          onKeyDown={onKeyDown}
          onClick={() => {
            select(key);
          }}
        >
          {text}
        </button>
      ))}
    </div>
  );
}
