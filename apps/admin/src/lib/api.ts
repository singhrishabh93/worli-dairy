// Thin fetch client for the Worli Dairy API. The admin is a pure browser
// client: the JWT lives in localStorage and every request is server-authorised
// by role (the API rejects non-ADMIN tokens on /admin routes).

export const API_URL =
  process.env.NEXT_PUBLIC_API_URL?.replace(/\/$/, "") || "http://localhost:8080";

const TOKEN_KEY = "worli.admin.token";
const USER_KEY = "worli.admin.user";

export type AdminUser = {
  id: string;
  name: string;
  phone: string;
  role: "ADMIN" | "CONSUMER" | "RIDER";
};

export function getToken(): string | null {
  if (typeof window === "undefined") return null;
  return window.localStorage.getItem(TOKEN_KEY);
}

export function getStoredUser(): AdminUser | null {
  if (typeof window === "undefined") return null;
  const raw = window.localStorage.getItem(USER_KEY);
  return raw ? (JSON.parse(raw) as AdminUser) : null;
}

export function setSession(token: string, user: AdminUser) {
  window.localStorage.setItem(TOKEN_KEY, token);
  window.localStorage.setItem(USER_KEY, JSON.stringify(user));
}

export function clearSession() {
  window.localStorage.removeItem(TOKEN_KEY);
  window.localStorage.removeItem(USER_KEY);
}

export class ApiError extends Error {
  code: string;
  status: number;
  constructor(status: number, code: string, message: string) {
    super(message);
    this.status = status;
    this.code = code;
  }
}

type Opts = { method?: string; body?: unknown; auth?: boolean; raw?: boolean };

export async function api<T = unknown>(path: string, opts: Opts = {}): Promise<T> {
  const { method = "GET", body, auth = true, raw = false } = opts;
  const headers: Record<string, string> = {};
  if (body !== undefined) headers["content-type"] = "application/json";
  if (auth) {
    const token = getToken();
    if (token) headers["authorization"] = `Bearer ${token}`;
  }

  const res = await fetch(`${API_URL}${path}`, {
    method,
    headers,
    body: body !== undefined ? JSON.stringify(body) : undefined,
  });

  if (raw) {
    if (!res.ok) throw new ApiError(res.status, "HTTP_ERROR", res.statusText);
    return (await res.text()) as unknown as T;
  }

  const text = await res.text();
  const data = text ? JSON.parse(text) : {};

  if (!res.ok) {
    const code = data?.error?.code ?? data?.code ?? "ERROR";
    const message = data?.error?.message ?? data?.message ?? res.statusText;
    if (res.status === 401) clearSession();
    throw new ApiError(res.status, code, message);
  }
  return data as T;
}

export function downloadUrl(path: string): string {
  return `${API_URL}${path}`;
}
