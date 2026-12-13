import type { ReactNode } from "react";
import { usePageTitle } from "../ui/ui";

export function ScreenTitle({
  title,
  detail,
}: {
  title: string;
  detail?: ReactNode;
}) {
  usePageTitle(`${title} · Projector`);
  return (
    <div className="screen-title">
      <h1>{title}</h1>
      {detail && <div className="screen-title-detail">{detail}</div>}
    </div>
  );
}
