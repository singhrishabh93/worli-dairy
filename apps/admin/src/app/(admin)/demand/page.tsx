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
          <p className="text-sm text-slate-500">
            Units to procure per product for the selected date.
          </p>
        </div>
        <div className="flex items-end gap-2">
          <div>
            <label className="label">Date (IST)</label>
            <input
              type="date"
              className="input"
              value={date}
              onChange={(e) => setDate(e.target.value)}
            />
          </div>
          <button className="btn-primary" onClick={() => load()}>
            Load
          </button>
          <button className="btn-ghost" onClick={downloadCsv} disabled={!data?.items.length}>
            Download CSV
          </button>
        </div>
      </div>

      {data && (
        <div className="flex items-center gap-3 text-sm">
          <span
            className={`badge ${
              data.locked
                ? "bg-slate-200 text-slate-600"
                : "bg-emerald-100 text-emerald-700"
            }`}
          >
            {data.locked ? "Locked (past cutoff)" : "Editable"}
          </span>
          <span className="text-slate-500">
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
          <p className="text-sm text-slate-400">No demand for {date}.</p>
        ) : (
          <div className="overflow-x-auto">
            <table className="w-full">
              <thead>
                <tr className="border-b border-slate-100">
                  <th className="th">Product</th>
                  <th className="th">Unit</th>
                  <th className="th">Category</th>
                  <th className="th text-right">Units</th>
                </tr>
              </thead>
              <tbody>
                {data.items.map((i) => (
                  <tr key={i.product} className="border-b border-slate-50">
                    <td className="td font-medium">{i.product}</td>
                    <td className="td text-slate-500">{i.unitLabel}</td>
                    <td className="td text-slate-500">{i.category}</td>
                    <td className="td text-right font-semibold">{i.units}</td>
                  </tr>
                ))}
                <tr className="bg-slate-50">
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
