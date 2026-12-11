import { useState } from "react";
import { api } from "../api/client";
import type { Settings } from "../api/types";
import { PopularityMeter } from "../public/league";
import { QueryView } from "../ui/query-view";
import { ErrorPanel, PageTitle, Panel } from "../ui/ui";
import { useOffice, useOfficeAction, useOfficeQuery } from "./context";

const fields = [
  ["Team salary cap", "salaryCap"], ["Individual salary maximum", "maxIndividualSalary"],
  ["Minimum roster size", "rosterMin"], ["Maximum roster size", "rosterMax"],
] as const;

function SettingsForm({ settings }: { settings: Settings }) {
  const [edits, setEdits] = useState<Partial<Settings>>({});
  const [reason, setReason] = useState("");
  const action = useOfficeAction();
  const caps = edits.salaryCap !== undefined || edits.maxIndividualSalary !== undefined;
  return <Panel title={`${settings.seasonYear} season limits`}>
    <form className="panel-pad stack" onSubmit={async (event) => {
      event.preventDefault();
      const saved = await action.run(() => action.api.patchSettings({ ...edits, reason: reason.trim(), confirmation: caps ? "CAPS" : undefined }),
        "League settings updated.", {
          title: "Change league limits?", detail: "These limits apply to all teams and affect future lineup and transaction validation.",
          label: "Save limits", phrase: caps ? "CAPS" : undefined,
        });
      if (saved) { setEdits({}); setReason(""); }
    }}>
      {action.error && <ErrorPanel error={action.error} />}
      <div className="office-form-grid">{fields.map(([label, key]) => <label className="form-label" key={key}>{label}
        <input className="field" type="number" required min={1} value={edits[key] ?? settings[key]} onChange={(event) => setEdits({ ...edits, [key]: event.target.valueAsNumber })} />
      </label>)}</div>
      <label className="form-label">Reason<input className="field" required value={reason} onChange={(event) => setReason(event.target.value)} /></label>
      <button className="action primary justify-self-start" disabled={action.busy || !Object.keys(edits).length || !reason.trim()}>Save league limits</button>
    </form>
  </Panel>;
}

export function SettingsPage() {
  const { api } = useOffice();
  const query = useOfficeQuery("office-settings", api.settings);
  return <><PageTitle title="League settings" /><QueryView query={query}>{(settings) => <SettingsForm settings={settings} />}</QueryView></>;
}

export function OfficePopularity() {
  const query = useOfficeQuery("office-popularity", api.popularity);
  const action = useOfficeAction();
  const [value, setValue] = useState("");
  const [reason, setReason] = useState("");
  return <>
    <PageTitle title="Popularity" detail="Publish a league-wide reading and the reason for its change." />
    <QueryView query={query}>{(data) => <Panel title="Current reading"><div className="panel-pad"><PopularityMeter data={data} /></div></Panel>}</QueryView>
    <Panel title="Adjust popularity"><form className="panel-pad stack" onSubmit={async (event) => {
      event.preventDefault();
      if (await action.run(() => action.api.popularity(Number(value), reason.trim()), "Popularity updated.", {
        title: `Set league popularity to ${value}?`, detail: "The new reading and its reason will be public.", label: "Publish reading",
      })) { setValue(""); setReason(""); }
    }}>
      {action.error && <ErrorPanel error={action.error} />}
      <label className="form-label max-w-48">New reading<input className="field" type="number" required min={0} max={100} value={value} onChange={(event) => setValue(event.target.value)} /></label>
      <label className="form-label">Reason<textarea className="field" rows={2} required value={reason} onChange={(event) => setReason(event.target.value)} /></label>
      <button className="action primary justify-self-start" disabled={action.busy || value === "" || !reason.trim()}>Publish reading</button>
    </form></Panel>
  </>;
}
