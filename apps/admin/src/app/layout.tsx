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
      <head>
        {/* On Apple devices the system stack resolves to real SF Pro; Inter is
            the closest substitute everywhere else (per the design spec). */}
        <link rel="preconnect" href="https://fonts.googleapis.com" />
        <link
          rel="preconnect"
          href="https://fonts.gstatic.com"
          crossOrigin="anonymous"
        />
        <link
          href="https://fonts.googleapis.com/css2?family=Inter:wght@300;400;500;600&display=swap"
          rel="stylesheet"
        />
      </head>
      <body>{children}</body>
    </html>
  );
}
