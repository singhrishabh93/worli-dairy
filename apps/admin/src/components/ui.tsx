"use client";

import { createContext, useCallback, useContext, useState } from "react";

export function Spinner({ label }: { label?: string }) {
  return (
    <div className="flex items-center gap-2 text-sm text-slate-400">
      <span className="h-4 w-4 animate-spin rounded-full border-2 border-slate-300 border-t-brand" />
      {label ?? "Loading…"}
    </div>
  );
}

export function StatCard({
  label,
  value,
  sub,
  accent,
}: {
  label: string;
  value: string;
  sub?: string;
  accent?: "green" | "amber" | "red" | "blue";
}) {
  const ring =
    accent === "green"
      ? "text-emerald-600"
      : accent === "amber"
      ? "text-amber-600"
      : accent === "red"
      ? "text-red-600"
      : "text-brand";
  return (
    <div className="card">
      <p className="text-xs font-semibold uppercase tracking-wide text-slate-500">
        {label}
      </p>
      <p className={`mt-1 text-2xl font-bold ${ring}`}>{value}</p>
      {sub && <p className="mt-1 text-xs text-slate-400">{sub}</p>}
    </div>
  );
}

export function StatusBadge({ status }: { status: string }) {
  const map: Record<string, string> = {
    DELIVERED: "bg-emerald-100 text-emerald-700",
    NOT_DELIVERED: "bg-red-100 text-red-700",
    PENDING: "bg-amber-100 text-amber-700",
    ACTIVE: "bg-emerald-100 text-emerald-700",
    PAUSED: "bg-amber-100 text-amber-700",
    CANCELLED: "bg-slate-100 text-slate-500",
  };
  return (
    <span className={`badge ${map[status] ?? "bg-slate-100 text-slate-600"}`}>
      {status.replace(/_/g, " ").toLowerCase()}
    </span>
  );
}

// --- Toast ---
type Toast = { id: number; message: string; kind: "ok" | "err" };
const ToastCtx = createContext<(message: string, kind?: "ok" | "err") => void>(
  () => {},
);

export function ToastProvider({ children }: { children: React.ReactNode }) {
  const [toasts, setToasts] = useState<Toast[]>([]);
  const push = useCallback((message: string, kind: "ok" | "err" = "ok") => {
    const id = Date.now() + Math.random();
    setToasts((t) => [...t, { id, message, kind }]);
    setTimeout(() => setToasts((t) => t.filter((x) => x.id !== id)), 4000);
  }, []);
  return (
    <ToastCtx.Provider value={push}>
      {children}
      <div className="fixed bottom-4 right-4 z-50 flex flex-col gap-2">
        {toasts.map((t) => (
          <div
            key={t.id}
            className={`rounded-lg px-4 py-2 text-sm text-white shadow-lg ${
              t.kind === "ok" ? "bg-slate-800" : "bg-red-600"
            }`}
          >
            {t.message}
          </div>
        ))}
      </div>
    </ToastCtx.Provider>
  );
}

export function useToast() {
  return useContext(ToastCtx);
}
