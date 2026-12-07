"use client";

import { useEffect, useState } from "react";
import { api } from "@/lib/api";
import { todayIST } from "@/lib/format";
import { Spinner, useToast } from "@/components/ui";

type Demand = {
  date: string;
  locked: boolean;
  items: { product: string; unitLabel: string; category: string; units: number }[];
};

function tomorrowIST(): string {
  const d = new Date(`${todayIST()}T00:00:00`);
  d.setDate(d.getDate() + 1);
  return d.toISOString().slice(0, 10);
}

export default function DemandPage() {
  const toast = useToast();
  const [date, setDate] = useState(tomorrowIST());
  const [data, setData] = useState<Demand | null>(null);
  const [loading, setLoading] = useState(true);
  const [busy, setBusy] = useState(false);

  async function load(d = date) {
    setLoading(true);
    try {
      setData(await api<Demand>(`/admin/demand?date=${d}`));
    } catch (e) {
      toast((e as Error).message, "err");
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    load();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  async function downloadCsv() {
    try {
      const csv = await api<string>(`/admin/demand.csv?date=${date}`, { raw: true });
      const blob = new Blob([csv], { type: "text/csv" });
      const url = URL.createObjectURL(blob);
      const a = document.createElement("a");
      a.href = url;
      a.download = `demand-${date}.csv`;
      a.click();
      URL.revokeObjectURL(url);
    } catch (e) {
      toast((e as Error).message, "err");
    }
  }

  async function regenerate() {
    setBusy(true);
    try {
      await api(`/admin/plan/generate`, { method: "POST", body: { date } });
      toast("Plan regenerated");
      await load();
    } catch (e) {
      toast((e as Error).message, "err");
    } finally {
      setBusy(false);
    }
  }

  const totalUnits = data?.items.reduce((n, i) => n + i.units, 0) ?? 0;

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-end justify-between gap-4">
        <div>
          <h1 className="text-2xl font-bold">Demand / packing sheet</h1>
          <p className="text-sm text-ink-muted">
            Units to procure per product for the selected date.
          </p>
        </div>
        <div className="flex w-full flex-col gap-3 sm:w-auto sm:flex-row sm:items-end">
          <div className="sm:w-44">
            <label className="label">Date (IST)</label>
            <input
              type="date"
              className="input"
              value={date}
              onChange={(e) => setDate(e.target.value)}
            />
          </div>
          <div className="flex gap-2">
            <button className="btn-primary flex-1 sm:flex-none" onClick={() => load()}>
              Load
            </button>
            <button
              className="btn-ghost flex-1 sm:flex-none"
              onClick={downloadCsv}
              disabled={!data?.items.length}
            >
              Download CSV
            </button>
          </div>
        </div>
      </div>

      {data && (
        <div className="flex items-center gap-3 text-sm">
          <span
            className={`badge ${
              data.locked
                ? "bg-black/5 text-ink-muted"
                : "bg-success/10 text-success"
            }`}
          >
            {data.locked ? "Locked (past cutoff)" : "Editable"}
          </span>
          <span className="text-ink-muted">
            {data.items.length} products · {totalUnits} units
          </span>
          {!data.locked && (
            <button
              className="text-xs text-brand hover:underline disabled:opacity-50"
              onClick={regenerate}
              disabled={busy}
            >
              {busy ? "Regenerating…" : "Regenerate plan"}
            </button>
          )}
        </div>
      )}

      <div className="card">
        {loading && !data ? (
          <Spinner />
        ) : !data?.items.length ? (
          <p className="text-sm text-ink-faint">No demand for {date}.</p>
        ) : (
          <div className="overflow-x-auto">
            <table className="w-full min-w-[460px]">
              <thead>
                <tr className="border-b border-hairline">
                  <th className="th">Product</th>
                  <th className="th">Unit</th>
                  <th className="th">Category</th>
                  <th className="th text-right">Units</th>
                </tr>
              </thead>
              <tbody>
                {data.items.map((i) => (
                  <tr key={i.product} className="border-b border-hairline/60">
                    <td className="td font-medium">{i.product}</td>
                    <td className="td text-ink-muted">{i.unitLabel}</td>
                    <td className="td text-ink-muted">{i.category}</td>
                    <td className="td text-right font-semibold">{i.units}</td>
                  </tr>
                ))}
                <tr className="bg-parchment">
                  <td className="td font-bold" colSpan={3}>
                    Total
                  </td>
                  <td className="td text-right font-bold">{totalUnits}</td>
                </tr>
              </tbody>
            </table>
          </div>
        )}
      </div>
    </div>
  );
}
