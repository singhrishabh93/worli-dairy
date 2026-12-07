"use client";

import { useEffect, useState } from "react";
import { api } from "@/lib/api";
import { formatPaise, rupeesToPaise, todayIST } from "@/lib/format";
import { Spinner, useToast } from "@/components/ui";

type Offer = {
  id: string;
  code: string | null;
  title: string;
  type: "SIGNUP_TRIAL" | "RECHARGE_BONUS" | "PREPAID_FREE_DAYS";
  valuePaise: number;
  thresholdPaise: number;
  trialDays: number;
  eligibility: "ALL" | "NEW_CUSTOMER";
  usageLimitPerCustomer: number;
  startDate: string;
  endDate: string;
  active: boolean;
  customersUsed: number;
  timesUsed: number;
  totalBenefitPaise: number;
};

const TYPE_LABEL: Record<Offer["type"], string> = {
  SIGNUP_TRIAL: "Signup trial",
  RECHARGE_BONUS: "Recharge bonus",
  PREPAID_FREE_DAYS: "Prepaid free days",
};

function valueLabel(o: Offer): string {
  if (o.type === "RECHARGE_BONUS")
    return `+${formatPaise(o.valuePaise)} on ${formatPaise(o.thresholdPaise)}`;
  if (o.type === "SIGNUP_TRIAL")
    return `${formatPaise(o.valuePaise)}/unit · ${o.trialDays}d`;
  return `${o.trialDays} free days on ${formatPaise(o.thresholdPaise)}`;
}

export default function OffersPage() {
  const toast = useToast();
  const [offers, setOffers] = useState<Offer[]>([]);
  const [loading, setLoading] = useState(true);
  const [showForm, setShowForm] = useState(false);

  async function load() {
    setLoading(true);
    try {
      const r = await api<{ offers: Offer[] }>("/offers/admin");
      setOffers(r.offers);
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

  async function toggleActive(o: Offer) {
    try {
      await api(`/offers/admin/${o.id}`, {
        method: "PATCH",
        body: { active: !o.active },
      });
      await load();
    } catch (e) {
      toast((e as Error).message, "err");
    }
  }

  return (
    <div className="space-y-6">
      <div className="flex flex-col gap-4 sm:flex-row sm:items-center sm:justify-between">
        <div>
          <h1 className="text-2xl font-bold">Offers</h1>
          <p className="text-sm text-ink-muted">
            Server-evaluated promotions — trials, recharge bonuses, prepaid days.
          </p>
        </div>
        <button
          className="btn-primary w-full sm:w-auto"
          onClick={() => setShowForm((s) => !s)}
        >
          {showForm ? "Close" : "New offer"}
        </button>
      </div>

      {showForm && (
        <OfferForm
          onCreated={async () => {
            setShowForm(false);
            await load();
          }}
        />
      )}

      {loading ? (
        <Spinner />
      ) : offers.length === 0 ? (
        <div className="card">
          <p className="text-sm text-ink-faint">No offers yet.</p>
        </div>
      ) : (
        <>
        {/* Mobile card list */}
        <div className="space-y-3 lg:hidden">
          {offers.map((o) => (
            <div key={o.id} className="card space-y-3 p-4">
              <div className="flex items-start justify-between gap-3">
                <div>
                  <div className="font-semibold">{o.title}</div>
                  {o.code && (
                    <div className="text-xs text-ink-faint">{o.code}</div>
                  )}
                  <div className="text-[13px] text-ink-muted">
                    {TYPE_LABEL[o.type]}
                  </div>
                </div>
                <button
                  className={`badge shrink-0 ${
                    o.active
                      ? "bg-success/10 text-success"
                      : "bg-black/5 text-ink-muted"
                  }`}
                  onClick={() => toggleActive(o)}
                >
                  {o.active ? "active" : "inactive"}
                </button>
              </div>
              <div className="text-[14px] text-ink">{valueLabel(o)}</div>
              <div className="grid grid-cols-2 gap-x-4 gap-y-2 text-[13px]">
                <div>
                  <div className="text-ink-faint">Eligibility</div>
                  <div className="text-ink-muted">
                    {o.eligibility === "NEW_CUSTOMER" ? "New only" : "All"}
                  </div>
                </div>
                <div>
                  <div className="text-ink-faint">Window</div>
                  <div className="text-ink-muted">
                    {String(o.startDate).slice(0, 10)} →{" "}
                    {String(o.endDate).slice(0, 10)}
                  </div>
                </div>
                <div>
                  <div className="text-ink-faint">Used</div>
                  <div className="text-ink-muted">
                    {o.timesUsed} ({o.customersUsed} cust)
                  </div>
                </div>
                <div>
                  <div className="text-ink-faint">Benefit paid</div>
                  <div className="text-ink-muted">
                    {formatPaise(o.totalBenefitPaise)}
                  </div>
                </div>
              </div>
            </div>
          ))}
        </div>

        {/* Desktop table */}
        <div className="hidden card overflow-x-auto p-0 lg:block">
          <table className="w-full">
            <thead>
              <tr className="border-b border-hairline">
                <th className="th">Offer</th>
                <th className="th">Type</th>
                <th className="th">Value</th>
                <th className="th">Eligibility</th>
                <th className="th">Window</th>
                <th className="th text-right">Used</th>
                <th className="th text-right">Benefit paid</th>
                <th className="th">Active</th>
              </tr>
            </thead>
            <tbody>
              {offers.map((o) => (
                <tr key={o.id} className="border-b border-hairline/60">
                  <td className="td">
                    <div className="font-medium">{o.title}</div>
                    {o.code && (
                      <div className="text-xs text-ink-faint">{o.code}</div>
                    )}
                  </td>
                  <td className="td text-ink-muted">{TYPE_LABEL[o.type]}</td>
                  <td className="td text-xs text-ink-muted">
                    {o.type === "RECHARGE_BONUS" &&
                      `+${formatPaise(o.valuePaise)} on ${formatPaise(o.thresholdPaise)}`}
                    {o.type === "SIGNUP_TRIAL" &&
                      `${formatPaise(o.valuePaise)}/unit · ${o.trialDays}d`}
                    {o.type === "PREPAID_FREE_DAYS" &&
                      `${o.trialDays} free days on ${formatPaise(o.thresholdPaise)}`}
                  </td>
                  <td className="td text-ink-muted">
                    {o.eligibility === "NEW_CUSTOMER" ? "New only" : "All"}
                  </td>
                  <td className="td text-xs text-ink-muted">
                    {String(o.startDate).slice(0, 10)} →{" "}
                    {String(o.endDate).slice(0, 10)}
                  </td>
                  <td className="td text-right">
                    {o.timesUsed}
                    <span className="text-xs text-ink-faint">
                      {" "}
                      ({o.customersUsed} cust)
                    </span>
                  </td>
                  <td className="td text-right">{formatPaise(o.totalBenefitPaise)}</td>
                  <td className="td">
                    <button
                      className={`badge ${
                        o.active
                          ? "bg-success/10 text-success"
                          : "bg-black/5 text-ink-muted"
                      }`}
                      onClick={() => toggleActive(o)}
                    >
                      {o.active ? "active" : "inactive"}
                    </button>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
        </>
      )}
    </div>
  );
}

function OfferForm({ onCreated }: { onCreated: () => void }) {
  const toast = useToast();
  const [busy, setBusy] = useState(false);
  const [type, setType] = useState<Offer["type"]>("RECHARGE_BONUS");
  const [title, setTitle] = useState("");
  const [code, setCode] = useState("");
  const [value, setValue] = useState("");
  const [threshold, setThreshold] = useState("");
  const [trialDays, setTrialDays] = useState("0");
  const [eligibility, setEligibility] = useState<Offer["eligibility"]>("ALL");
  const [usageLimit, setUsageLimit] = useState("1");
  const [startDate, setStartDate] = useState(todayIST());
  const [endDate, setEndDate] = useState(todayIST());

  async function submit(e: React.FormEvent) {
    e.preventDefault();
    if (!title.trim()) return toast("Title is required", "err");
    setBusy(true);
    try {
      await api("/offers/admin", {
        method: "POST",
        body: {
          title: title.trim(),
          code: code.trim() || undefined,
          type,
          valuePaise: value ? rupeesToPaise(Number(value)) : 0,
          thresholdPaise: threshold ? rupeesToPaise(Number(threshold)) : 0,
          trialDays: Number(trialDays) || 0,
          eligibility,
          usageLimitPerCustomer: Number(usageLimit) || 1,
          startDate,
          endDate,
          active: true,
        },
      });
      toast("Offer created");
      onCreated();
    } catch (err) {
      toast((err as Error).message, "err");
      setBusy(false);
    }
  }

  return (
    <div className="card">
      <form onSubmit={submit} className="grid grid-cols-1 gap-4 md:grid-cols-3">
        <div className="md:col-span-1">
          <label className="label">Type</label>
          <select
            className="input"
            value={type}
            onChange={(e) => setType(e.target.value as Offer["type"])}
          >
            <option value="RECHARGE_BONUS">Recharge bonus</option>
            <option value="SIGNUP_TRIAL">Signup trial</option>
            <option value="PREPAID_FREE_DAYS">Prepaid free days</option>
          </select>
        </div>
        <div className="md:col-span-1">
          <label className="label">Title</label>
          <input className="input" value={title} onChange={(e) => setTitle(e.target.value)} />
        </div>
        <div className="md:col-span-1">
          <label className="label">Code (optional)</label>
          <input className="input" value={code} onChange={(e) => setCode(e.target.value)} />
        </div>

        <div>
          <label className="label">
            {type === "SIGNUP_TRIAL" ? "Trial price / unit (₹)" : "Bonus value (₹)"}
          </label>
          <input
            className="input"
            type="number"
            min="0"
            step="0.01"
            value={value}
            onChange={(e) => setValue(e.target.value)}
          />
        </div>
        <div>
          <label className="label">Threshold (₹)</label>
          <input
            className="input"
            type="number"
            min="0"
            step="0.01"
            value={threshold}
            onChange={(e) => setThreshold(e.target.value)}
          />
        </div>
        <div>
          <label className="label">Trial / free days</label>
          <input
            className="input"
            type="number"
            min="0"
            value={trialDays}
            onChange={(e) => setTrialDays(e.target.value)}
          />
        </div>

        <div>
          <label className="label">Eligibility</label>
          <select
            className="input"
            value={eligibility}
            onChange={(e) => setEligibility(e.target.value as Offer["eligibility"])}
          >
            <option value="ALL">All customers</option>
            <option value="NEW_CUSTOMER">New customers only</option>
          </select>
        </div>
        <div>
          <label className="label">Usage limit / customer</label>
          <input
            className="input"
            type="number"
            min="1"
            value={usageLimit}
            onChange={(e) => setUsageLimit(e.target.value)}
          />
        </div>
        <div className="grid grid-cols-2 gap-2">
          <div>
            <label className="label">Start</label>
            <input
              className="input"
              type="date"
              value={startDate}
              onChange={(e) => setStartDate(e.target.value)}
            />
          </div>
          <div>
            <label className="label">End</label>
            <input
              className="input"
              type="date"
              value={endDate}
              onChange={(e) => setEndDate(e.target.value)}
            />
          </div>
        </div>

        <div className="md:col-span-3">
          <button className="btn-primary" disabled={busy}>
            {busy ? "Creating…" : "Create offer"}
          </button>
        </div>
      </form>
    </div>
  );
}
