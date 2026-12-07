"use client";

import { useState } from "react";
import { useRouter } from "next/navigation";
import { api, ApiError, setSession, type AdminUser } from "@/lib/api";

export default function LoginPage() {
  const router = useRouter();
  const [phone, setPhone] = useState("9999999999");
  const [otp, setOtp] = useState("");
  const [devOtp, setDevOtp] = useState<string | null>(null);
  const [step, setStep] = useState<"phone" | "otp">("phone");
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);

  async function requestOtp(e: React.FormEvent) {
    e.preventDefault();
    setError(null);
    setBusy(true);
    try {
      const res = await api<{ sent: boolean; devOtp?: string }>(
        "/auth/request-otp",
        { method: "POST", body: { phone }, auth: false },
      );
      if (res.devOtp) {
        setDevOtp(res.devOtp);
        setOtp(res.devOtp);
      }
      setStep("otp");
    } catch (err) {
      setError(err instanceof ApiError ? err.message : "Could not send OTP");
    } finally {
      setBusy(false);
    }
  }

  async function verify(e: React.FormEvent) {
    e.preventDefault();
    setError(null);
    setBusy(true);
    try {
      const res = await api<{ token: string; user: AdminUser }>(
        "/auth/verify-otp",
        { method: "POST", body: { phone, otp }, auth: false },
      );
      if (res.user.role !== "ADMIN") {
        setError("This account is not an admin. Use the admin login.");
        setBusy(false);
        return;
      }
      setSession(res.token, res.user);
      router.replace("/dashboard");
    } catch (err) {
      setError(err instanceof ApiError ? err.message : "Verification failed");
      setBusy(false);
    }
  }

  return (
    <div className="flex min-h-screen items-center justify-center p-4">
      <div className="w-full max-w-sm">
        <div className="mb-6 text-center">
          <div className="mx-auto mb-3 flex h-12 w-12 items-center justify-center rounded-xl bg-brand text-xl font-bold text-white">
            W
          </div>
          <h1 className="text-xl font-bold">Worli Dairy</h1>
          <p className="text-sm text-slate-500">Operations console</p>
        </div>

        <div className="card">
          {step === "phone" ? (
            <form onSubmit={requestOtp} className="space-y-4">
              <div>
                <label className="label">Admin phone</label>
                <input
                  className="input"
                  value={phone}
                  onChange={(e) => setPhone(e.target.value)}
                  placeholder="9999999999"
                  inputMode="numeric"
                  autoFocus
                />
              </div>
              {error && <p className="text-sm text-red-600">{error}</p>}
              <button className="btn-primary w-full" disabled={busy}>
                {busy ? "Sending…" : "Send OTP"}
              </button>
            </form>
          ) : (
            <form onSubmit={verify} className="space-y-4">
              <div>
                <label className="label">Enter OTP</label>
                <input
                  className="input tracking-[0.3em]"
                  value={otp}
                  onChange={(e) => setOtp(e.target.value)}
                  placeholder="______"
                  inputMode="numeric"
                  autoFocus
                />
                {devOtp && (
                  <p className="mt-1 text-xs text-slate-400">
                    Dev OTP prefilled: <b>{devOtp}</b>
                  </p>
                )}
              </div>
              {error && <p className="text-sm text-red-600">{error}</p>}
              <button className="btn-primary w-full" disabled={busy}>
                {busy ? "Verifying…" : "Sign in"}
              </button>
              <button
                type="button"
                className="w-full text-xs text-slate-400 hover:text-slate-600"
                onClick={() => {
                  setStep("phone");
                  setError(null);
                }}
              >
                Use a different number
              </button>
            </form>
          )}
        </div>
      </div>
    </div>
  );
}
