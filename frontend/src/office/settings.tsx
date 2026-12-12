import { useState } from "react";
import { api } from "../api/client";
import type { Settings } from "../api/types";
import { PopularityMeter } from "../public/league";
import { seasonLabel } from "../ui/format";
import { OfficeQueryView } from "./query-view";
import { ErrorPanel, PageTitle, Panel } from "../ui/ui";
import { useOffice, useOfficeAction, useOfficeQuery } from "./context";

const fields = [
  ["Team salary cap", "salaryCap", 1, 1000], ["Individual salary maximum", "maxIndividualSalary", 1, 1000],
  ["Minimum roster size", "rosterMin", 5, 100], ["Maximum roster size", "rosterMax", 5, 100],
] as const;

function SettingsForm({ settings, disabled }: { settings: Settings; disabled: boolean }) {
  const [edits, setEdits] = useState<Partial<Settings>>({});
  const [reason, setReason] = useState("");
  const action = useOfficeAction("settings", "teams", "free-agency", "trade-validation");
  const values = { ...settings, ...edits };
  const patch = Object.fromEntries(fields.filter(([, key]) => values[key] !== settings[key]).map(([, key]) => [key, values[key]]));
  const caps = "salaryCap" in patch || "maxIndividualSalary" in patch;
  const invalid = fields.some(([, key, min, max]) => !Number.isInteger(values[key]) || values[key] < min || values[key] > max);
  const constraint = values.rosterMin > values.rosterMax ? "The minimum roster size must be at most the maximum roster size." :
    values.salaryCap < values.rosterMin ? "The cap must cover at least one salary unit per required roster spot." :
    values.maxIndividualSalary > values.salaryCap ? "The individual maximum must be at most the team cap." : null;
  const canSave = !disabled && !action.busy && !invalid && !constraint && Object.keys(patch).length > 0 && Boolean(reason.trim());
  return <Panel title={`${seasonLabel(settings.seasonYear)} season limits`}>
    <form className="panel-pad stack" onSubmit={async (event) => {
      event.preventDefault();
      if (!canSave) return;
      const saved = await action.run(async () => {
        const current = await action.api.settings();
        if (current.seasonYear !== settings.seasonYear) {
          action.refresh(["settings"]);
          throw new Error("The active season changed. Review the limits for the new season.");
        }
        return action.api.patchSettings({ ...patch, expectedSeasonYear: settings.seasonYear, reason: reason.trim(), confirmation: caps ? "CAPS" : undefined });
      },
        "League settings updated.", {
          title: "Change league limits?", detail: "These limits apply to all teams and affect future lineup and transaction validation.",
          label: "Save limits", phrase: caps ? "CAPS" : undefined,
        });
      if (saved) { setEdits({}); setReason(""); }
    }}>
      {action.error && <ErrorPanel error={action.error} />}
      <div className="office-form-grid">{fields.map(([label, key, min, max]) => <label className="form-label" key={key}>{label}
        <input className="field" type="number" required disabled={action.busy || disabled} min={min} max={key === "maxIndividualSalary" && Number.isFinite(values.salaryCap) ? values.salaryCap : max} value={Number.isNaN(values[key]) ? "" : values[key]} onChange={(event) => setEdits({ ...edits, [key]: event.target.valueAsNumber })} />
      </label>)}</div>
      {constraint && <p className="text-loss" role="alert">{constraint}</p>}
      <label className="form-label">Reason<input className="field" required disabled={action.busy || disabled} value={reason} onChange={(event) => setReason(event.target.value)} /></label>
      <button className="action primary justify-self-start" disabled={!canSave}>Save league limits</button>
    </form>
  </Panel>;
}

export function SettingsPage() {
  const { api } = useOffice();
  const query = useOfficeQuery("office-settings", api.settings, 15_000, "settings");
  return <><PageTitle title="League settings" /><OfficeQueryView query={query}>{(settings) => <SettingsForm key={settings.seasonYear} settings={settings} disabled={query.refreshing || Boolean(query.error)} />}</OfficeQueryView></>;
}

export function OfficePopularity() {
  const query = useOfficeQuery("office-popularity", api.popularity, 0, "popularity");
  const action = useOfficeAction("popularity");
  const [value, setValue] = useState("");
  const [reason, setReason] = useState("");
  return <>
    <PageTitle title="Popularity" detail="Publish a league-wide reading and the reason for its change." />
    <OfficeQueryView query={query}>{(data) => <Panel title="Current reading"><div className="panel-pad"><PopularityMeter data={data} /></div></Panel>}</OfficeQueryView>
    <Panel title="Adjust popularity"><form className="panel-pad stack" onSubmit={async (event) => {
      event.preventDefault();
      if (await action.run(() => action.api.popularity(Number(value), reason.trim()), "Popularity updated.", {
        title: `Set league popularity to ${value}?`, detail: "The new reading and its reason will be public.", label: "Publish reading",
      })) { setValue(""); setReason(""); }
    }}>
      {action.error && <ErrorPanel error={action.error} />}
      <label className="form-label max-w-48">New reading<input className="field" type="number" required disabled={action.busy} min={0} max={100} value={value} onChange={(event) => setValue(event.target.value)} /></label>
      <label className="form-label">Reason<textarea className="field" rows={2} required disabled={action.busy} value={reason} onChange={(event) => setReason(event.target.value)} /></label>
      <button className="action primary justify-self-start" disabled={action.busy || value === "" || !reason.trim()}>Publish reading</button>
    </form></Panel>
  </>;
}
