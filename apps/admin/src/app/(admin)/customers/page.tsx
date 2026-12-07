"use client";

import { useEffect, useMemo, useState } from "react";
import { api } from "@/lib/api";
import { formatPaise, rupeesToPaise } from "@/lib/format";
import { Spinner, StatusBadge, useToast } from "@/components/ui";

type Customer = {
  customerId: string;
  name: string;
  phone: string;
  walletBalancePaise: number;
  addressLine: string | null;
  area: string | null;
  streakCount: number;
  assignedRider: string | null;
  assignedRiderId: string | null;
  subscriptions: {
    id: string;
    product: string;
    quantity: number;
    frequency: string;
    status: string;
  }[];
};
type Rider = { riderId: string; name: string; phone: string };

export default function CustomersPage() {
  const toast = useToast();
  const [customers, setCustomers] = useState<Customer[]>([]);
  const [riders, setRiders] = useState<Rider[]>([]);
  const [loading, setLoading] = useState(true);
  const [q, setQ] = useState("");
  const [adjust, setAdjust] = useState<Customer | null>(null);

  async function load() {
    setLoading(true);
    try {
      const [c, r] = await Promise.all([
        api<{ customers: Customer[] }>("/admin/customers"),
        api<{ riders: Rider[] }>("/admin/riders"),
      ]);
      setCustomers(c.customers);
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

  const filtered = useMemo(() => {
    const needle = q.trim().toLowerCase();
    if (!needle) return customers;
    return customers.filter(
      (c) =>
        c.name.toLowerCase().includes(needle) ||
        c.phone.includes(needle) ||
        (c.area ?? "").toLowerCase().includes(needle),
    );
  }, [customers, q]);

  async function assign(customerId: string, riderId: string) {
    try {
      await api("/admin/riders/assign", {
        method: "POST",
        body: { customerId, riderId },
      });
      toast("Rider assigned");
      await load();
    } catch (e) {
      toast((e as Error).message, "err");
    }
  }

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-end justify-between gap-4">
        <div>
          <h1 className="text-2xl font-bold">Customers</h1>
          <p className="text-sm text-ink-muted">{customers.length} total</p>
        </div>
        <input
          className="input w-full sm:max-w-xs"
          placeholder="Search name / phone / area"
          value={q}
          onChange={(e) => setQ(e.target.value)}
        />
      </div>

      {loading ? (
        <Spinner />
      ) : filtered.length === 0 ? (
        <div className="card">
          <p className="text-sm text-ink-faint">No customers match “{q}”.</p>
        </div>
      ) : (
        <>
        {/* Mobile card list */}
        <div className="space-y-3 lg:hidden">
          {filtered.map((c) => (
            <div key={c.customerId} className="card space-y-3 p-4">
              <div className="flex items-start justify-between gap-3">
                <div>
                  <div className="font-semibold">{c.name}</div>
                  <div className="text-[13px] text-ink-faint">{c.phone}</div>
                  <div className="text-[13px] text-ink-muted">
                    {c.area ?? "—"}
                  </div>
                </div>
                <div className="text-right">
                  <div
                    className={`font-semibold ${
                      c.walletBalancePaise < 0 ? "text-danger" : ""
                    }`}
                  >
                    {formatPaise(c.walletBalancePaise)}
                  </div>
                  <div className="text-[13px] text-ink-faint">
                    {c.streakCount}🔥 streak
                  </div>
                </div>
              </div>

              <div className="flex flex-col gap-1">
                {c.subscriptions.length === 0 ? (
                  <span className="text-[13px] text-ink-faint">
                    No subscriptions
                  </span>
                ) : (
                  c.subscriptions.map((s) => (
                    <div
                      key={s.id}
                      className="flex flex-wrap items-center gap-2 text-[13px]"
                    >
                      <span>
                        {s.quantity}× {s.product}
                      </span>
                      <span className="text-ink-faint">{s.frequency}</span>
                      <StatusBadge status={s.status} />
                    </div>
                  ))
                )}
              </div>

              <div className="flex items-center gap-2">
                <select
                  className="input flex-1 py-2 text-[14px]"
                  value={c.assignedRiderId ?? ""}
                  onChange={(e) => assign(c.customerId, e.target.value)}
                >
                  <option value="" disabled>
                    Assign rider…
                  </option>
                  {riders.map((r) => (
                    <option key={r.riderId} value={r.riderId}>
                      {r.name}
                    </option>
                  ))}
                </select>
                <button
                  className="btn-ghost shrink-0 px-4 py-2 text-[14px]"
                  onClick={() => setAdjust(c)}
                >
                  Wallet
                </button>
              </div>
            </div>
          ))}
        </div>

        {/* Desktop table */}
        <div className="hidden card overflow-x-auto p-0 lg:block">
          <table className="w-full">
            <thead>
              <tr className="border-b border-hairline">
                <th className="th">Customer</th>
                <th className="th">Area</th>
                <th className="th">Subscriptions</th>
                <th className="th text-right">Streak</th>
                <th className="th text-right">Wallet</th>
                <th className="th">Rider</th>
                <th className="th"></th>
              </tr>
            </thead>
            <tbody>
              {filtered.map((c) => (
                <tr key={c.customerId} className="border-b border-hairline/60 align-top">
                  <td className="td">
                    <div className="font-medium">{c.name}</div>
                    <div className="text-xs text-ink-faint">{c.phone}</div>
                  </td>
                  <td className="td text-ink-muted">{c.area ?? "—"}</td>
                  <td className="td">
                    <div className="flex flex-col gap-1">
                      {c.subscriptions.length === 0 && (
                        <span className="text-xs text-ink-faint">None</span>
                      )}
                      {c.subscriptions.map((s) => (
                        <div key={s.id} className="flex items-center gap-2 text-xs">
                          <span>
                            {s.quantity}× {s.product}
                          </span>
                          <span className="text-ink-faint">{s.frequency}</span>
                          <StatusBadge status={s.status} />
                        </div>
                      ))}
                    </div>
                  </td>
                  <td className="td text-right">{c.streakCount}🔥</td>
                  <td
                    className={`td text-right font-semibold ${
                      c.walletBalancePaise < 0 ? "text-danger" : ""
                    }`}
                  >
                    {formatPaise(c.walletBalancePaise)}
                  </td>
                  <td className="td">
                    <select
                      className="input py-1 text-xs"
                      value={c.assignedRiderId ?? ""}
                      onChange={(e) => assign(c.customerId, e.target.value)}
                    >
                      <option value="" disabled>
                        Unassigned
                      </option>
                      {riders.map((r) => (
                        <option key={r.riderId} value={r.riderId}>
                          {r.name}
                        </option>
                      ))}
                    </select>
                  </td>
                  <td className="td">
                    <button
                      className="btn-ghost px-2 py-1 text-xs"
                      onClick={() => setAdjust(c)}
                    >
                      Adjust wallet
                    </button>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
        </>
      )}

      {adjust && (
        <WalletModal
          customer={adjust}
          onClose={() => setAdjust(null)}
          onDone={async () => {
            setAdjust(null);
            await load();
          }}
        />
      )}
    </div>
  );
}

function WalletModal({
  customer,
  onClose,
  onDone,
}: {
  customer: Customer;
  onClose: () => void;
  onDone: () => void;
}) {
  const toast = useToast();
  const [rupees, setRupees] = useState("");
  const [sign, setSign] = useState<1 | -1>(1);
  const [reason, setReason] = useState("");
  const [busy, setBusy] = useState(false);

  async function submit(e: React.FormEvent) {
    e.preventDefault();
    const amount = Number(rupees);
    if (!amount || amount <= 0) return toast("Enter a positive amount", "err");
    if (!reason.trim()) return toast("Reason is required", "err");
    setBusy(true);
    try {
      await api(`/admin/customers/${customer.customerId}/wallet`, {
        method: "POST",
        body: { amountPaise: sign * rupeesToPaise(amount), reason: reason.trim() },
      });
      toast("Wallet adjusted");
      onDone();
    } catch (err) {
      toast((err as Error).message, "err");
      setBusy(false);
    }
  }

  return (
    <div
      className="fixed inset-0 z-50 flex items-center justify-center bg-black/30 p-4"
      onClick={onClose}
    >
      <div className="w-full max-w-sm card" onClick={(e) => e.stopPropagation()}>
        <h2 className="text-lg font-bold">Adjust wallet</h2>
        <p className="mb-4 text-sm text-ink-muted">
          {customer.name} · current {formatPaise(customer.walletBalancePaise)}
        </p>
        <form onSubmit={submit} className="space-y-4">
          <div className="flex gap-2">
            <button
              type="button"
              className={sign === 1 ? "btn-primary flex-1" : "btn-ghost flex-1"}
              onClick={() => setSign(1)}
            >
              Credit
            </button>
            <button
              type="button"
              className={sign === -1 ? "btn-danger flex-1" : "btn-ghost flex-1"}
              onClick={() => setSign(-1)}
            >
              Debit
            </button>
          </div>
          <div>
            <label className="label">Amount (₹)</label>
            <input
              className="input"
              type="number"
              min="0"
              step="0.01"
              value={rupees}
              onChange={(e) => setRupees(e.target.value)}
              autoFocus
            />
          </div>
          <div>
            <label className="label">Reason (required — stored on ledger)</label>
            <input
              className="input"
              value={reason}
              onChange={(e) => setReason(e.target.value)}
              placeholder="e.g. Goodwill credit for missed delivery"
            />
          </div>
          <div className="flex gap-2">
            <button type="button" className="btn-ghost flex-1" onClick={onClose}>
              Cancel
            </button>
            <button className="btn-primary flex-1" disabled={busy}>
              {busy ? "Saving…" : "Apply"}
            </button>
          </div>
        </form>
      </div>
    </div>
  );
}
