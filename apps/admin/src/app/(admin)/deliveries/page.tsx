"use client";

import { useEffect, useState } from "react";
import { api } from "@/lib/api";
import { formatPaise, pct, todayIST } from "@/lib/format";
import { Spinner, StatCard, useToast } from "@/components/ui";

type Status = {
  date: string;
  totals: { delivered: number; pending: number; notDelivered: number };
  routes: {
    rider: string;
    delivered: number;
    pending: number;
    notDelivered: number;
  }[];
};
type Reports = {
  date: string;
  totalStops: number;
  deliveredCount: number;
  notDeliveredCount: number;
  notDeliveredRate: number;
  revenuePaise: number;
};

export default function DeliveriesPage() {
  const toast = useToast();
  const [date, setDate] = useState(todayIST());
  const [status, setStatus] = useState<Status | null>(null);
  const [reports, setReports] = useState<Reports | null>(null);
  const [loading, setLoading] = useState(true);
  const [busy, setBusy] = useState(false);

  async function load(d = date) {
    setLoading(true);
    try {
      const [s, r] = await Promise.all([
        api<Status>(`/admin/delivery-status?date=${d}`),
        api<Reports>(`/admin/reports?date=${d}`),
      ]);
      setStatus(s);
      setReports(r);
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

  async function sweep() {
    setBusy(true);
    try {
      const res = await api<{ swept?: number }>(`/admin/plan/sweep`, {
        method: "POST",
        body: { date },
      });
      toast(`Swept missed-window deliveries${res.swept != null ? `: ${res.swept}` : ""}`);
      await load();
    } catch (e) {
      toast((e as Error).message, "err");
    } finally {
      setBusy(false);
    }
  }

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-end justify-between gap-4">
        <div>
          <h1 className="text-2xl font-bold">Delivery status</h1>
          <p className="text-sm text-slate-500">
            Live per-rider progress and daily revenue.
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
          <button className="btn-ghost" onClick={sweep} disabled={busy} title="Mark pending stops past the 07:00 lockout as not-delivered">
            {busy ? "Sweeping…" : "Sweep missed window"}
          </button>
        </div>
      </div>

      {loading && !status ? (
        <Spinner />
      ) : status && reports ? (
        <>
          <div className="grid grid-cols-2 gap-4 lg:grid-cols-4">
            <StatCard label="Delivered" value={String(status.totals.delivered)} accent="green" />
            <StatCard label="Pending" value={String(status.totals.pending)} accent="amber" />
            <StatCard label="Not delivered" value={String(status.totals.notDelivered)} accent="red" />
            <StatCard label="Revenue" value={formatPaise(reports.revenuePaise)} accent="blue" />
          </div>

          <div className="card">
            <h2 className="mb-3 text-sm font-semibold uppercase tracking-wide text-slate-500">
              Routes · not-delivered rate {pct(reports.notDeliveredRate)}
            </h2>
            {status.routes.length === 0 ? (
              <p className="text-sm text-slate-400">No stops for {date}.</p>
            ) : (
              <div className="overflow-x-auto">
                <table className="w-full">
                  <thead>
                    <tr className="border-b border-slate-100">
                      <th className="th">Rider</th>
                      <th className="th text-right">Delivered</th>
                      <th className="th text-right">Pending</th>
                      <th className="th text-right">Not delivered</th>
                    </tr>
                  </thead>
                  <tbody>
                    {status.routes.map((r) => (
                      <tr key={r.rider} className="border-b border-slate-50">
                        <td className="td font-medium">{r.rider}</td>
                        <td className="td text-right text-emerald-600">{r.delivered}</td>
                        <td className="td text-right text-amber-600">{r.pending}</td>
                        <td className="td text-right text-red-600">{r.notDelivered}</td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            )}
          </div>
        </>
      ) : null}
    </div>
  );
}
