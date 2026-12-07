"use client";

import { useEffect, useState } from "react";
import Link from "next/link";
import { usePathname, useRouter } from "next/navigation";
import { clearSession, getStoredUser, getToken, type AdminUser } from "@/lib/api";
import { ToastProvider } from "@/components/ui";

const NAV = [
  { href: "/dashboard", label: "Dashboard" },
  { href: "/demand", label: "Demand" },
  { href: "/deliveries", label: "Deliveries" },
  { href: "/customers", label: "Customers" },
  { href: "/riders", label: "Riders" },
  { href: "/offers", label: "Offers" },
  { href: "/settings", label: "Settings" },
];

export default function AdminLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  const router = useRouter();
  const pathname = usePathname();
  const [user, setUser] = useState<AdminUser | null>(null);
  const [ready, setReady] = useState(false);
  const [menuOpen, setMenuOpen] = useState(false);

  useEffect(() => {
    if (!getToken()) {
      router.replace("/login");
      return;
    }
    setUser(getStoredUser());
    setReady(true);
  }, [router]);

  useEffect(() => {
    setMenuOpen(false);
  }, [pathname]);

  if (!ready) {
    return (
      <div className="flex min-h-screen items-center justify-center text-ink-faint">
        Loading…
      </div>
    );
  }

  function logout() {
    clearSession();
    router.replace("/login");
  }

  const current = NAV.find((n) => pathname.startsWith(n.href))?.label ?? "Admin";

  return (
    <ToastProvider>
      <div className="min-h-screen">
        {/* Global nav — thin black bar (Apple signature) */}
        <div className="bg-black text-white">
          <div className="mx-auto flex h-11 max-w-content items-center justify-between px-4 sm:px-6">
            <Link
              href="/dashboard"
              className="flex items-center gap-2 text-[13px] font-semibold tracking-tight"
            >
              <span className="flex h-7 w-7 items-center justify-center rounded-md bg-white">
                {/* eslint-disable-next-line @next/next/no-img-element */}
                <img
                  src="/worli-logo.png"
                  alt="Worli Dairy"
                  className="h-5 w-auto"
                />
              </span>
              Worli Dairy
            </Link>
            <div className="flex items-center gap-4 text-[12px] text-white/70">
              {user?.name && (
                <span className="hidden sm:inline">{user.name}</span>
              )}
              <button
                className="transition hover:text-white"
                onClick={logout}
              >
                Sign out
              </button>
            </div>
          </div>
        </div>

        {/* Sub-nav — frosted parchment, sticky */}
        <header className="surface-glass sticky top-0 z-40">
          <div className="mx-auto flex h-[52px] max-w-content items-center justify-between px-4 sm:px-6">
            <span className="text-[21px] font-semibold tracking-tight">
              {current}
            </span>

            {/* Desktop links */}
            <nav className="hidden items-center gap-1 lg:flex">
              {NAV.map((item) => {
                const active = pathname.startsWith(item.href);
                return (
                  <Link
                    key={item.href}
                    href={item.href}
                    className={`rounded-pill px-3 py-1.5 text-[14px] transition ${
                      active
                        ? "font-semibold text-action"
                        : "text-ink-muted hover:text-ink"
                    }`}
                  >
                    {item.label}
                  </Link>
                );
              })}
            </nav>

            {/* Mobile menu button */}
            <button
              className="flex h-9 w-9 items-center justify-center rounded-full text-ink lg:hidden"
              aria-label="Menu"
              aria-expanded={menuOpen}
              onClick={() => setMenuOpen((o) => !o)}
            >
              <svg width="20" height="20" viewBox="0 0 20 20" fill="none">
                {menuOpen ? (
                  <path
                    d="M5 5l10 10M15 5L5 15"
                    stroke="currentColor"
                    strokeWidth="1.6"
                    strokeLinecap="round"
                  />
                ) : (
                  <path
                    d="M3 6h14M3 10h14M3 14h14"
                    stroke="currentColor"
                    strokeWidth="1.6"
                    strokeLinecap="round"
                  />
                )}
              </svg>
            </button>
          </div>

          {/* Mobile dropdown */}
          {menuOpen && (
            <nav className="border-t border-hairline/60 bg-parchment/95 px-2 py-2 lg:hidden">
              {NAV.map((item) => {
                const active = pathname.startsWith(item.href);
                return (
                  <Link
                    key={item.href}
                    href={item.href}
                    className={`block rounded-xl px-4 py-3 text-[17px] transition ${
                      active
                        ? "bg-white font-semibold text-action"
                        : "text-ink hover:bg-white/60"
                    }`}
                  >
                    {item.label}
                  </Link>
                );
              })}
            </nav>
          )}
        </header>

        <main className="mx-auto max-w-content px-4 py-8 sm:px-6 sm:py-12">
          {children}
        </main>
      </div>
    </ToastProvider>
  );
}
