import { useEffect, useRef, type ReactNode } from "react";
import { maxOffset, pageSize } from "./data";

export function usePageFocus(
  offset: number,
  ready: boolean,
  change: (offset: number) => void,
) {
  const heading = useRef<HTMLHeadingElement>(null);
  const pending = useRef<{ offset: number; control: Element | null }>(null);
  useEffect(() => {
    function cancel() {
      pending.current = null;
    }
    document.addEventListener("focusin", cancel);
    return () => {
      document.removeEventListener("focusin", cancel);
    };
  }, []);
  useEffect(() => {
    if (pending.current?.offset !== offset) {
      pending.current = null;
      return;
    }
    if (!ready) return;
    const { control } = pending.current;
    pending.current = null;
    if (
      document.activeElement !== control &&
      document.activeElement !== document.body
    )
      return;
    heading.current?.scrollIntoView({ block: "start" });
    heading.current?.focus({ preventScroll: true });
  }, [offset, ready]);
  function goTo(next: number) {
    pending.current = { offset: next, control: document.activeElement };
    change(next);
  }
  return { heading, goTo };
}

export function ResultsPage({
  title,
  offset,
  count,
  nextOffset,
  change,
  children,
}: {
  title: string;
  offset: number;
  count: number;
  nextOffset: number | null | undefined;
  change: (offset: number) => void;
  children: ReactNode;
}) {
  const { heading, goTo } = usePageFocus(
    offset,
    nextOffset !== undefined,
    change,
  );
  const validNext =
    nextOffset != null && nextOffset <= maxOffset ? nextOffset : null;
  return (
    <section className="stack">
      <h2 className="text-[24px]" tabIndex={-1} ref={heading}>
        {title}
      </h2>
      {children}
      {nextOffset !== undefined && (offset > 0 || validNext !== null) && (
        <div className="cluster">
          {offset > 0 && count === 0 ? (
            <button
              className="action"
              type="button"
              onClick={() => {
                goTo(0);
              }}
            >
              First page
            </button>
          ) : (
            <>
              <button
                className="action"
                type="button"
                disabled={!offset}
                onClick={() => {
                  goTo(Math.max(0, offset - pageSize));
                }}
              >
                Previous
              </button>
              <span className="text-muted text-sm">
                {offset + 1}–{offset + count}
              </span>
              <button
                className="action"
                type="button"
                disabled={validNext === null}
                onClick={() => {
                  if (validNext !== null) goTo(validNext);
                }}
              >
                Next
              </button>
            </>
          )}
        </div>
      )}
    </section>
  );
}
