import type { Metadata } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: "Worli Dairy — Admin",
  description: "Operations console for Worli Dairy",
};

export default function RootLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  return (
    <html lang="en">
      <body>{children}</body>
    </html>
  );
}
