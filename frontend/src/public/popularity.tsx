import type { Popularity } from "../api/types";
import { signed } from "../ui/format";
import { Empty } from "../ui/ui";
import "./popularity.css";

export function PopularityDelta({ value }: { value: number }) {
  return (
    <span
      className={`badge ${value > 0 ? "text-win" : value < 0 ? "text-loss" : ""}`}
    >
      {signed(value)}
    </span>
  );
}

export function PopularityMeter({ data }: { data: Popularity }) {
  const latest = data.history.at(-1);
  return (
    <div className="popularity-meter">
      <div className="popularity-value">
        <span className="display">{data.value}</span>
        <span className="text-muted">/ 100</span>
        {latest && (
          <PopularityDelta value={latest.newValue - latest.previousValue} />
        )}
      </div>
      <div
        className="popularity-track"
        role="meter"
        aria-label="League popularity"
        aria-valuenow={data.value}
        aria-valuemin={0}
        aria-valuemax={100}
        aria-valuetext={
          latest
            ? `${String(data.value)} out of 100, previous ${String(latest.previousValue)}`
            : `${String(data.value)} out of 100`
        }
      >
        <span style={{ width: `${String(data.value)}%` }} />
        {latest && (
          <i
            style={{
              left: `${String(Math.max(0, Math.min(100, latest.previousValue)))}%`,
            }}
          />
        )}
      </div>
      <p className="free-text popularity-reason">
        {latest?.reason ?? "No popularity changes recorded this season."}
      </p>
    </div>
  );
}

export function PopularityChart({ data }: { data: Popularity }) {
  const { history } = data;
  const first = history[0];
  const latest = history.at(-1);
  if (!first || !latest)
    return <Empty>No popularity changes recorded this season.</Empty>;
  const values = [
    first.previousValue,
    ...history.map((point) => point.newValue),
  ];
  const points = values.map(
    (value, index) =>
      [(index * 600) / (values.length - 1), (100 - value) * 2] as const,
  );
  return (
    <div
      className="popularity-chart"
      role="img"
      aria-label={`Popularity moved from ${String(first.previousValue)} to ${String(latest.newValue)} across ${String(history.length)} ${history.length === 1 ? "update" : "updates"}.`}
    >
      <div className="popularity-axis" aria-hidden="true">
        {[100, 75, 50, 25, 0].map((value) => (
          <span key={value}>{value}</span>
        ))}
      </div>
      <svg viewBox="0 0 600 200" preserveAspectRatio="none" aria-hidden="true">
        {[0, 50, 100, 150, 200].map((y) => (
          <path
            key={y}
            d={`M0 ${String(y)}H600`}
            vectorEffect="non-scaling-stroke"
          />
        ))}
        <polyline
          points={points.map((point) => point.join(",")).join(" ")}
          fill="none"
          vectorEffect="non-scaling-stroke"
        />
      </svg>
    </div>
  );
}
