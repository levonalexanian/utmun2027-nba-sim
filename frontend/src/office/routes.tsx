import { Route, Routes } from "react-router";
import { PageTitle } from "../ui/ui";
import { AuditPage, Dashboard, SimulatePage } from "./core";
import { OfficeDraftPage } from "./draft";
import { ExpansionPage } from "./expansion";
import { FreeAgencyPage } from "./free-agency";
import { OfficeShell } from "./office-shell";
import { OfficePopularity, SettingsPage } from "./settings";
import { RostersPage, TacticsPage } from "./team-tools";
import { TradesPage } from "./trades";

export default function OfficeRoutes() {
  return <OfficeShell><Routes>
    <Route path="/office" element={<Dashboard />} />
    <Route path="/office/trades" element={<TradesPage />} />
    <Route path="/office/free-agency" element={<FreeAgencyPage />} />
    <Route path="/office/expansion" element={<ExpansionPage />} />
    <Route path="/office/draft" element={<OfficeDraftPage />} />
    <Route path="/office/simulate" element={<SimulatePage />} />
    <Route path="/office/rosters" element={<RostersPage />} />
    <Route path="/office/tactics" element={<TacticsPage />} />
    <Route path="/office/settings" element={<SettingsPage />} />
    <Route path="/office/popularity" element={<OfficePopularity />} />
    <Route path="/office/audit" element={<AuditPage />} />
    <Route path="*" element={<PageTitle title="Office page unavailable" />} />
  </Routes></OfficeShell>;
}
