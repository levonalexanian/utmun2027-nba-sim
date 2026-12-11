import { useLocation } from "react-router";
import { ScreenDraft, ScreenPopularity, ScreenResults } from "./boards";
import { ScreenShell } from "./screen";

export default function ScreenRoutes() {
  const { pathname } = useLocation();
  const view = pathname.split("/")[2] || "standings";
  return <ScreenShell view={view}>{
    view === "draft" ? <ScreenDraft /> : view === "results" ? <ScreenResults /> : view === "popularity" ? <ScreenPopularity /> : undefined
  }</ScreenShell>;
}
