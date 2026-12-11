import { useEffect, useRef, type ReactNode } from "react";
import { maxOffset, pageSize } from "./data";

export function ResultsPage({ title, offset, count, nextOffset, change, children }: {
  title: string; offset: number; count: number; nextOffset: number | null | undefined;
  change: (offset: number) => void; children: ReactNode;
}) {
  const heading = useRef<HTMLHeadingElement>(null);
  const focus = useRef(false);
  useEffect(() => {
    if (!focus.current || nextOffset === undefined) return;
    focus.current = false;
    heading.current?.scrollIntoView?.({ block: "start" });
    heading.current?.focus({ preventScroll: true });
  }, [offset, nextOffset]);
  function goTo(next: number) {
    focus.current = true;
    change(next);
  }
  const validNext = nextOffset != null && nextOffset <= maxOffset ? nextOffset : null;
  return <section className="stack">
    <h2 className="text-[24px]" tabIndex={-1} ref={heading}>{title}</h2>
    {children}
    {nextOffset !== undefined && (offset > 0 || validNext !== null) && <div className="cluster">
      {offset > 0 && count === 0 ? <button className="action" type="button" onClick={() => goTo(0)}>First page</button> : <>
        <button className="action" type="button" disabled={!offset} onClick={() => goTo(Math.max(0, offset - pageSize))}>Previous</button>
        <span className="text-muted text-sm">{offset + 1}–{offset + count}</span>
        <button className="action" type="button" disabled={validNext === null} onClick={() => validNext !== null && goTo(validNext)}>Next</button>
      </>}
    </div>}
  </section>;
}
