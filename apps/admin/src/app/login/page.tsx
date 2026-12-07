"use client";

import { useState } from "react";
import { useRouter } from "next/navigation";
import { api, ApiError, setSession, type AdminUser } from "@/lib/api";

export default function LoginPage() {
  const router = useRouter();
  const [phone, setPhone] = useState(""); // never prefilled — placeholder only
  const [otp, setOtp] = useState("");
  const [devHint, setDevHint] = useState<string | null>(null);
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
      // Show the demo code as a hint only — do NOT prefill the field.
      if (res.devOtp) setDevHint(res.devOtp);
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
        setError("This account is not an admin.");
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
    <div className="flex min-h-screen items-center justify-center bg-parchment p-4">
      <div className="w-full max-w-sm">
        <div className="mb-8 text-center">
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img
            src="/worli-logo.png"
            alt="Worli Dairy"
            className="mx-auto mb-3 h-28 w-auto"
          />
          <p className="text-[15px] text-ink-muted">Admin console</p>
        </div>

        <div className="card">
          {step === "phone" ? (
            <form onSubmit={requestOtp} className="space-y-5">
              <div>
                <label className="label">Admin phone</label>
                <input
                  className="input text-[17px]"
                  value={phone}
                  onChange={(e) =>
                    setPhone(e.target.value.replace(/\D/g, "").slice(0, 10))
                  }
                  placeholder="9999999999"
                  inputMode="numeric"
                  maxLength={10}
                  autoComplete="off"
                  autoFocus
                />
              </div>
              {error && <p className="text-[14px] text-danger">{error}</p>}
              <button
                className="btn-primary w-full"
                disabled={busy || phone.length !== 10}
              >
                {busy ? "Sending…" : "Send OTP"}
              </button>
            </form>
          ) : (
            <form onSubmit={verify} className="space-y-5">
              <div>
                <label className="label">Enter OTP</label>
                <input
                  className="input text-center text-[20px] tracking-[0.4em]"
                  value={otp}
                  onChange={(e) =>
                    setOtp(e.target.value.replace(/\D/g, "").slice(0, 6))
                  }
                  placeholder="______"
                  inputMode="numeric"
                  maxLength={6}
                  autoComplete="off"
                  autoFocus
                />
                {devHint && (
                  <p className="mt-2 text-[13px] text-ink-faint">
                    Demo OTP: <b className="text-ink-muted">{devHint}</b>
                  </p>
                )}
              </div>
              {error && <p className="text-[14px] text-danger">{error}</p>}
              <button
                className="btn-primary w-full"
                disabled={busy || otp.length !== 6}
              >
                {busy ? "Verifying…" : "Sign in"}
              </button>
              <button
                type="button"
                className="w-full text-[13px] text-ink-faint transition hover:text-ink-muted"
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
        <p className="mt-6 text-center text-[12px] text-ink-faint">
          Worli Dairy · operations
        </p>
      </div>
    </div>
  );
}
