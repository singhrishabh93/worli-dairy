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
          <p className="text-sm text-ink-muted">
            Live per-rider progress and daily revenue.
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
              onClick={sweep}
              disabled={busy}
              title="Mark pending stops past the 07:00 lockout as not-delivered"
            >
              {busy ? "Sweeping…" : "Sweep missed window"}
            </button>
          </div>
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
            <h2 className="mb-3 text-sm font-semibold uppercase tracking-wide text-ink-muted">
              Routes · not-delivered rate {pct(reports.notDeliveredRate)}
            </h2>
            {status.routes.length === 0 ? (
              <p className="text-sm text-ink-faint">No stops for {date}.</p>
            ) : (
              <div className="overflow-x-auto">
                <table className="w-full min-w-[460px]">
                  <thead>
                    <tr className="border-b border-hairline">
                      <th className="th">Rider</th>
                      <th className="th text-right">Delivered</th>
                      <th className="th text-right">Pending</th>
                      <th className="th text-right">Not delivered</th>
                    </tr>
                  </thead>
                  <tbody>
                    {status.routes.map((r) => (
                      <tr key={r.rider} className="border-b border-hairline/60">
                        <td className="td font-medium">{r.rider}</td>
                        <td className="td text-right text-success">{r.delivered}</td>
                        <td className="td text-right text-warn">{r.pending}</td>
                        <td className="td text-right text-danger">{r.notDelivered}</td>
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
