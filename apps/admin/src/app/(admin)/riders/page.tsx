"use client";

import { useEffect, useState } from "react";
import { api } from "@/lib/api";
import { Spinner, useToast } from "@/components/ui";

type Rider = {
  riderId: string;
  name: string;
  phone: string;
  assignedCustomers: number;
};

export default function RidersPage() {
  const toast = useToast();
  const [riders, setRiders] = useState<Rider[]>([]);
  const [loading, setLoading] = useState(true);
  const [name, setName] = useState("");
  const [phone, setPhone] = useState("");
  const [busy, setBusy] = useState(false);

  async function load() {
    setLoading(true);
    try {
      const r = await api<{ riders: Rider[] }>("/admin/riders");
      setRiders(r.riders);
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

  async function add(e: React.FormEvent) {
    e.preventDefault();
    if (!name.trim() || !/^\d{10}$/.test(phone)) {
      return toast("Enter a name and a valid 10-digit phone", "err");
    }
    setBusy(true);
    try {
      await api("/admin/riders", {
        method: "POST",
        body: { name: name.trim(), phone },
      });
      toast("Rider added");
      setName("");
      setPhone("");
      await load();
    } catch (e) {
      toast((e as Error).message, "err");
    } finally {
      setBusy(false);
    }
  }

  return (
    <div className="space-y-6">
      <div>
        <h1 className="text-2xl font-bold">Riders</h1>
        <p className="text-sm text-ink-muted">{riders.length} total</p>
      </div>

      <div className="grid grid-cols-1 gap-6 lg:grid-cols-3">
        <div className="card lg:col-span-2 overflow-x-auto">
          {loading ? (
            <Spinner />
          ) : (
            <table className="w-full">
              <thead>
                <tr className="border-b border-hairline">
                  <th className="th">Name</th>
                  <th className="th">Phone</th>
                  <th className="th text-right">Assigned customers</th>
                </tr>
              </thead>
              <tbody>
                {riders.map((r) => (
                  <tr key={r.riderId} className="border-b border-hairline/60">
                    <td className="td font-medium">{r.name}</td>
                    <td className="td text-ink-muted">{r.phone}</td>
                    <td className="td text-right">{r.assignedCustomers}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          )}
        </div>

        <div className="card">
          <h2 className="mb-4 text-sm font-semibold uppercase tracking-wide text-ink-muted">
            Add rider
          </h2>
          <form onSubmit={add} className="space-y-4">
            <div>
              <label className="label">Name</label>
              <input
                className="input"
                value={name}
                onChange={(e) => setName(e.target.value)}
              />
            </div>
            <div>
              <label className="label">Phone</label>
              <input
                className="input"
                value={phone}
                onChange={(e) =>
                  setPhone(e.target.value.replace(/\D/g, "").slice(0, 10))
                }
                placeholder="7000000003"
                inputMode="numeric"
                maxLength={10}
              />
            </div>
            <button className="btn-primary w-full" disabled={busy}>
              {busy ? "Adding…" : "Add rider"}
            </button>
          </form>
        </div>
      </div>
    </div>
  );
}
