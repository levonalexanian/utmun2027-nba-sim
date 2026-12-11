import { Route, Routes } from "react-router";
import { PageTitle } from "../ui/ui";
import { AuditPage, Dashboard, SimulatePage } from "./core";
import { OfficeShell } from "./office-shell";
import { RostersPage, TacticsPage } from "./team-tools";

export default function OfficeRoutes() {
  return <OfficeShell><Routes>
    <Route path="/office" element={<Dashboard />} />
    <Route path="/office/simulate" element={<SimulatePage />} />
    <Route path="/office/rosters" element={<RostersPage />} />
    <Route path="/office/tactics" element={<TacticsPage />} />
    <Route path="/office/audit" element={<AuditPage />} />
    <Route path="*" element={<PageTitle title="Office page unavailable" />} />
  </Routes></OfficeShell>;
}
