"use client";

import { createContext, useCallback, useContext, useState } from "react";

export function Spinner({ label }: { label?: string }) {
  return (
    <div className="flex items-center gap-2 py-8 text-[15px] text-ink-faint">
      <span className="h-4 w-4 animate-spin rounded-full border-2 border-hairline border-t-action" />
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
  const tone =
    accent === "green"
      ? "text-success"
      : accent === "amber"
      ? "text-warn"
      : accent === "red"
      ? "text-danger"
      : accent === "blue"
      ? "text-action"
      : "text-ink";
  return (
    <div className="card p-5">
      <p className="text-[12px] font-semibold uppercase tracking-[0.04em] text-ink-muted">
        {label}
      </p>
      <p className={`mt-2 text-[32px] font-semibold leading-none tracking-tight ${tone}`}>
        {value}
      </p>
      {sub && <p className="mt-2 text-[13px] text-ink-faint">{sub}</p>}
    </div>
  );
}

export function StatusBadge({ status }: { status: string }) {
  const map: Record<string, string> = {
    DELIVERED: "bg-success/10 text-success",
    NOT_DELIVERED: "bg-danger/10 text-danger",
    PENDING: "bg-warn/10 text-warn",
    ACTIVE: "bg-success/10 text-success",
    PAUSED: "bg-warn/10 text-warn",
    CANCELLED: "bg-black/5 text-ink-muted",
  };
  return (
    <span className={`badge ${map[status] ?? "bg-black/5 text-ink-muted"}`}>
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
      <div className="fixed bottom-5 right-5 z-50 flex flex-col gap-2">
        {toasts.map((t) => (
          <div
            key={t.id}
            className={`rounded-2xl px-5 py-3 text-[15px] text-white shadow-product ${
              t.kind === "ok" ? "bg-ink" : "bg-danger"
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
