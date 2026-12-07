"use client";

import { useEffect, useState } from "react";
import { api } from "@/lib/api";
import { Spinner, useToast } from "@/components/ui";

type Settings = { cutoffHour: number; lockoutHour: number };

function hourLabel(h: number): string {
  const ampm = h < 12 ? "AM" : "PM";
  const hr = h % 12 === 0 ? 12 : h % 12;
  return `${hr}:00 ${ampm}`;
}

export default function SettingsPage() {
  const toast = useToast();
  const [settings, setSettings] = useState<Settings | null>(null);
  const [cutoff, setCutoff] = useState(20);
  const [lockout, setLockout] = useState(7);
  const [loading, setLoading] = useState(true);
  const [busy, setBusy] = useState(false);

  async function load() {
    setLoading(true);
    try {
      const r = await api<{ settings: Settings }>("/settings");
      setSettings(r.settings);
      setCutoff(r.settings.cutoffHour);
      setLockout(r.settings.lockoutHour);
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

  async function save(e: React.FormEvent) {
    e.preventDefault();
    setBusy(true);
    try {
      const r = await api<{ settings: Settings }>("/settings", {
        method: "PATCH",
        body: { cutoffHour: cutoff, lockoutHour: lockout },
      });
      setSettings(r.settings);
      toast("Settings saved — scheduler picks these up live");
    } catch (e) {
      toast((e as Error).message, "err");
    } finally {
      setBusy(false);
    }
  }

  if (loading) return <Spinner />;

  return (
    <div className="max-w-xl space-y-6">
      <div>
        <h1 className="text-2xl font-bold">Settings</h1>
        <p className="text-sm text-ink-muted">
          Server-authoritative cutoff and rider lockout (IST). The hourly
          scheduler reads these live.
        </p>
      </div>

      <form onSubmit={save} className="card space-y-5">
        <div>
          <label className="label">Order cutoff hour (IST)</label>
          <select
            className="input"
            value={cutoff}
            onChange={(e) => setCutoff(Number(e.target.value))}
          >
            {Array.from({ length: 24 }, (_, h) => (
              <option key={h} value={h}>
                {hourLabel(h)}
              </option>
            ))}
          </select>
          <p className="mt-1 text-xs text-ink-faint">
            Changes after {hourLabel(cutoff)} apply from the day after tomorrow.
          </p>
        </div>

        <div>
          <label className="label">Rider lockout hour (IST)</label>
          <select
            className="input"
            value={lockout}
            onChange={(e) => setLockout(Number(e.target.value))}
          >
            {Array.from({ length: 24 }, (_, h) => (
              <option key={h} value={h}>
                {hourLabel(h)}
              </option>
            ))}
          </select>
          <p className="mt-1 text-xs text-ink-faint">
            Riders cannot mark deliveries after {hourLabel(lockout)}.
          </p>
        </div>

        <div className="flex items-center gap-3">
          <button className="btn-primary" disabled={busy}>
            {busy ? "Saving…" : "Save settings"}
          </button>
          {settings && (
            <span className="text-xs text-ink-faint">
              Current: cutoff {hourLabel(settings.cutoffHour)} · lockout{" "}
              {hourLabel(settings.lockoutHour)}
            </span>
          )}
        </div>
      </form>
    </div>
  );
}
