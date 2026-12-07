"use client";

import { useEffect, useState } from "react";
import { api } from "@/lib/api";
import { formatPaise, pct } from "@/lib/format";
import { Spinner, StatCard, useToast } from "@/components/ui";

type Dashboard = {
  today: string;
  customerCount: number;
  status: {
    date: string;
    totals: { delivered: number; pending: number; notDelivered: number };
    routes: {
      rider: string;
      delivered: number;
      pending: number;
      notDelivered: number;
    }[];
  };
  reports: {
    totalStops: number;
    deliveredCount: number;
    notDeliveredCount: number;
    notDeliveredRate: number;
    revenuePaise: number;
  };
};

export default function DashboardPage() {
  const toast = useToast();
  const [data, setData] = useState<Dashboard | null>(null);
  const [loading, setLoading] = useState(true);

  async function load() {
    setLoading(true);
    try {
      setData(await api<Dashboard>("/admin/dashboard"));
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

  if (loading && !data) return <Spinner label="Loading dashboard…" />;
  if (!data) return null;

  const { status, reports } = data;

  return (
    <div className="space-y-6">
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-2xl font-bold">Today — {data.today}</h1>
          <p className="text-sm text-slate-500">
            Live operations overview (IST)
          </p>
        </div>
        <button className="btn-ghost" onClick={load}>
          Refresh
        </button>
      </div>

      <div className="grid grid-cols-2 gap-4 lg:grid-cols-4">
        <StatCard
          label="Delivered"
          value={String(status.totals.delivered)}
          accent="green"
        />
        <StatCard
          label="Pending"
          value={String(status.totals.pending)}
          accent="amber"
        />
        <StatCard
          label="Not delivered"
          value={String(status.totals.notDelivered)}
          accent="red"
        />
        <StatCard label="Customers" value={String(data.customerCount)} accent="blue" />
      </div>

      <div className="grid grid-cols-1 gap-4 lg:grid-cols-3">
        <StatCard
          label="Revenue today"
          value={formatPaise(reports.revenuePaise)}
          sub={`${reports.deliveredCount} delivered charges`}
          accent="green"
        />
        <StatCard
          label="Total stops"
          value={String(reports.totalStops)}
          sub="materialised deliveries"
        />
        <StatCard
          label="Not-delivered rate"
          value={pct(reports.notDeliveredRate)}
          accent={reports.notDeliveredRate > 0.1 ? "red" : "blue"}
        />
      </div>

      <div className="card">
        <h2 className="mb-3 text-sm font-semibold uppercase tracking-wide text-slate-500">
          By rider
        </h2>
        {status.routes.length === 0 ? (
          <p className="text-sm text-slate-400">No stops for today yet.</p>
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
                    <td className="td text-right text-emerald-600">
                      {r.delivered}
                    </td>
                    <td className="td text-right text-amber-600">{r.pending}</td>
                    <td className="td text-right text-red-600">
                      {r.notDelivered}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </div>
    </div>
  );
}
