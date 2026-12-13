import type { ReactElement } from "react";
import { Route, Routes } from "react-router";
import { PageTitle } from "../ui/ui";
import { AuditPage } from "./audit";
import { Dashboard } from "./core";
import { SimulatePage } from "./simulate";
import { OfficeDraftPage } from "./draft";
import { ExpansionPage } from "./expansion";
import { FreeAgencyPage } from "./free-agency";
import { OfficeShell, type OfficePage } from "./office-shell";
import { OfficePopularity, SettingsPage } from "./settings";
import { RostersPage, TacticsPage } from "./team-tools";
import { TradesPage } from "./trades";

const pages: readonly (OfficePage & { element: ReactElement })[] = [
  { path: "", label: "Dashboard", element: <Dashboard /> },
  { path: "trades", label: "Trades", element: <TradesPage />, shortcut: "t" },
  { path: "free-agency", label: "Free Agency", element: <FreeAgencyPage /> },
  { path: "expansion", label: "Expansion Draft", element: <ExpansionPage /> },
  {
    path: "draft",
    label: "Draft",
    element: <OfficeDraftPage />,
    shortcut: "d",
  },
  {
    path: "simulate",
    label: "Simulate",
    element: <SimulatePage />,
    shortcut: "s",
  },
  { path: "rosters", label: "Rosters", element: <RostersPage /> },
  { path: "tactics", label: "Tactics & Staff", element: <TacticsPage /> },
  { path: "settings", label: "Settings", element: <SettingsPage /> },
  { path: "popularity", label: "Popularity", element: <OfficePopularity /> },
  { path: "audit", label: "Audit Log", element: <AuditPage />, shortcut: "a" },
];

export default function OfficeRoutes() {
  return (
    <OfficeShell pages={pages}>
      <Routes>
        {pages.map(({ path, element }) =>
          path ? (
            <Route key={path} path={path} element={element} />
          ) : (
            <Route key={path} index element={element} />
          ),
        )}
        <Route
          path="*"
          element={<PageTitle title="Office page unavailable" />}
        />
      </Routes>
    </OfficeShell>
  );
}
