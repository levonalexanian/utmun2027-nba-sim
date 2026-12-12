import { useState } from "react";
import { api } from "../api/client";
import { ApiError } from "../api/transport";
import { publicPoll } from "../ui/polling";
import type { Settings } from "../api/types";
import { PopularityMeter } from "../public/popularity";
import { seasonLabel } from "../ui/format";
import { OfficeQueryView } from "./query-view";
import { ErrorPanel, PageTitle, Panel } from "../ui/ui";
import { useOffice, useOfficeAction, useOfficeQuery } from "./context";
import { submitAsync } from "./fields";

const fields = [
  ["Team salary cap", "salaryCap", 1, 1000],
  ["Individual salary maximum", "maxIndividualSalary", 1, 1000],
  ["Minimum roster size", "rosterMin", 5, 100],
  ["Maximum roster size", "rosterMax", 5, 100],
] as const;

type Key = (typeof fields)[number][1];
type Edits = Partial<Record<Key, { original: number; value: number }>>;
const salary = (key: Key) =>
  key === "salaryCap" || key === "maxIndividualSalary";

function SettingsForm({
  settings,
  disabled,
}: {
  settings: Settings;
  disabled: boolean;
}) {
  const [edits, setEdits] = useState<Edits>({});
  const [reason, setReason] = useState("");
  const action = useOfficeAction(
    "settings",
    "teams",
    "free-agency",
    "trade-validation",
  );
  const values = { ...settings };
  for (const [, key] of fields)
    values[key] = edits[key]?.value ?? settings[key];
  const dirty = fields.filter(([, key]) => edits[key]);
  const conflicts = dirty.filter(
    ([, key]) => edits[key]?.original !== settings[key],
  );
  const patch = Object.fromEntries(dirty.map(([, key]) => [key, values[key]]));
  const expectedSettings = Object.fromEntries(
    dirty.map(([, key]) => [key, settings[key]]),
  );
  function update(key: Key, value: number) {
    setEdits((current) =>
      value === settings[key]
        ? Object.fromEntries(
            Object.entries(current).filter(([field]) => field !== key),
          )
        : {
            ...current,
            [key]: { original: current[key]?.original ?? settings[key], value },
          },
    );
  }
  const caps = "salaryCap" in patch || "maxIndividualSalary" in patch;
  const invalid = fields.filter(
    ([, key, min, max]) =>
      !Number.isInteger(values[key]) || values[key] < min || values[key] > max,
  );
  const constraint =
    values.rosterMin > values.rosterMax
      ? "The minimum roster size must be at most the maximum roster size."
      : values.salaryCap < values.rosterMin
        ? "The cap must cover at least one salary unit per required roster spot."
        : values.maxIndividualSalary > values.salaryCap
          ? "The individual maximum must be at most the team cap."
          : null;
  const canSave =
    !disabled &&
    !action.busy &&
    !invalid.length &&
    !conflicts.length &&
    !constraint &&
    Object.keys(patch).length > 0 &&
    Boolean(reason.trim());
  return (
    <Panel title={`${seasonLabel(settings.seasonYear)} season limits`}>
      <form
        className="panel-pad stack"
        onSubmit={submitAsync(async (event) => {
          event.preventDefault();
          if (!canSave) return;
          const saved = await action.run(
            async () => {
              const current = await action.api.settings();
              if (current.seasonYear !== settings.seasonYear) {
                action.refresh(["settings"]);
                throw new Error(
                  "The active season changed. Review the limits for the new season.",
                );
              }
              if (dirty.some(([, key]) => current[key] !== settings[key])) {
                action.refresh(["settings"]);
                throw new Error(
                  "League limits changed. Review the current values.",
                );
              }
              try {
                return await action.api.patchSettings({
                  ...patch,
                  expectedSettings,
                  expectedSeasonYear: settings.seasonYear,
                  reason: reason.trim(),
                  ...(caps ? { confirmation: "CAPS" } : {}),
                });
              } catch (error) {
                if (error instanceof ApiError && error.status === 409)
                  action.refresh(["settings"]);
                throw error;
              }
            },
            "League settings updated.",
            {
              title: "Change league limits?",
              detail: `Delegates will see this reason in the public transaction feed. “${reason.trim()}”`,
              content: (
                <ul>
                  {dirty.map(([label, key]) => (
                    <li key={key}>
                      {label} · {settings[key]} → {values[key]} ·{" "}
                      {salary(key)
                        ? seasonLabel(settings.seasonYear)
                        : "League-wide until changed"}
                    </li>
                  ))}
                </ul>
              ),
              label: "Save limits",
              phrase: caps ? "CAPS" : undefined,
            },
          );
          if (saved) {
            setEdits({});
            setReason("");
          }
        })}
      >
        {action.error && <ErrorPanel error={action.error} />}
        {[
          "Season salary limits",
          "League-wide roster limits · apply to future seasons until changed",
        ].map((title, index) => (
          <fieldset key={title} disabled={action.busy || disabled}>
            <legend className="mb-2 font-semibold">{title}</legend>
            <div className="office-form-grid">
              {fields
                .filter(([, key]) => salary(key) === (index === 0))
                .map(([label, key, min, max]) => {
                  const error = invalid.some(([, name]) => name === key);
                  return (
                    <div key={key} className="grid gap-2">
                      <label className="form-label">
                        {label}
                        <input
                          className="field"
                          type="number"
                          required
                          disabled={action.busy || disabled}
                          min={min}
                          max={
                            key === "maxIndividualSalary" &&
                            Number.isFinite(values.salaryCap)
                              ? Math.min(values.salaryCap, max)
                              : max
                          }
                          aria-invalid={error}
                          aria-describedby={error ? `${key}-error` : undefined}
                          value={Number.isNaN(values[key]) ? "" : values[key]}
                          onChange={(event) => {
                            update(key, event.target.valueAsNumber);
                          }}
                        />
                      </label>
                      {error && (
                        <p
                          id={`${key}-error`}
                          className="text-loss"
                          role="alert"
                        >
                          {label} must be a whole number from {min} to {max}.
                        </p>
                      )}
                    </div>
                  );
                })}
            </div>
          </fieldset>
        ))}
        {conflicts.map(([label, key]) => (
          <div className="cluster" key={key}>
            <p role="alert">
              {label} changed from {edits[key]?.original} to {settings[key]}{" "}
              while you were editing.
            </p>
            <button
              type="button"
              className="action"
              onClick={() => {
                update(key, settings[key]);
              }}
            >
              Use current value
            </button>
          </div>
        ))}
        {constraint && (
          <p className="text-loss" role="alert">
            {constraint}
          </p>
        )}
        <label className="form-label">
          Reason
          <input
            aria-describedby="reason-visibility"
            className="field"
            required
            disabled={action.busy || disabled}
            value={reason}
            onChange={(event) => {
              setReason(event.target.value);
            }}
          />
        </label>
        <p className="text-muted" id="reason-visibility">
          This reason will appear in the public transaction feed.
        </p>
        <button
          className="action primary justify-self-start"
          disabled={!canSave}
        >
          Save league limits
        </button>
      </form>
    </Panel>
  );
}

export function SettingsPage() {
  const { api } = useOffice();
  const query = useOfficeQuery(
    "office-settings",
    api.settings,
    15_000,
    "settings",
  );
  return (
    <>
      <PageTitle title="League settings" />
      <OfficeQueryView query={query}>
        {(settings) => (
          <SettingsForm
            key={settings.seasonYear}
            settings={settings}
            disabled={query.refreshing || Boolean(query.error)}
          />
        )}
      </OfficeQueryView>
    </>
  );
}

export function OfficePopularity() {
  const query = useOfficeQuery(
    "office-popularity",
    api.popularity,
    publicPoll,
    "popularity",
  );
  const action = useOfficeAction("popularity");
  const current = query.data;
  const ready =
    current !== undefined &&
    !query.error &&
    !query.stale &&
    !query.refreshing &&
    !query.loading;
  const [value, setValue] = useState("");
  const [reason, setReason] = useState("");
  return (
    <>
      <PageTitle
        title="Popularity"
        detail="Publish a league-wide reading and the reason for its change."
      />
      <OfficeQueryView query={query}>
        {(data) => (
          <Panel title="Current reading">
            <div className="panel-pad">
              <PopularityMeter data={data} />
            </div>
          </Panel>
        )}
      </OfficeQueryView>
      <Panel title="Adjust popularity">
        <form
          className="panel-pad stack"
          onSubmit={submitAsync(async (event) => {
            event.preventDefault();
            if (!ready) return;
            if (
              await action.run(
                async () => {
                  if ((await api.popularity()).value !== current.value) {
                    action.refresh(["popularity"]);
                    throw new Error(
                      "Popularity changed. Review the current reading.",
                    );
                  }
                  return action.api.popularity(Number(value), reason.trim());
                },
                "Popularity updated.",
                {
                  title: `Set league popularity to ${value}?`,
                  detail: `${String(current.value)} → ${value}. The new reading and its reason will be public.`,
                  label: "Publish reading",
                },
              )
            ) {
              setValue("");
              setReason("");
            }
          })}
        >
          {action.error && <ErrorPanel error={action.error} />}
          <label className="form-label max-w-48">
            New reading
            <input
              className="field"
              type="number"
              required
              disabled={action.busy}
              min={0}
              max={100}
              value={value}
              onChange={(event) => {
                setValue(event.target.value);
              }}
            />
          </label>
          <label className="form-label">
            Reason
            <textarea
              className="field"
              rows={2}
              required
              disabled={action.busy}
              value={reason}
              onChange={(event) => {
                setReason(event.target.value);
              }}
            />
          </label>
          <button
            className="action primary justify-self-start"
            disabled={!ready || action.busy || value === "" || !reason.trim()}
          >
            Publish reading
          </button>
        </form>
      </Panel>
    </>
  );
}
