import type { Config } from "tailwindcss";

// Apple-inspired design tokens (see docs DESIGN-apple.md).
// Single blue accent (#0066cc), near-black ink, parchment canvas, hairline
// borders, one soft product shadow. Status greens/ambers/reds are kept for
// operational meaning but tuned to Apple's system palette.
const config: Config = {
  content: ["./src/**/*.{ts,tsx}"],
  theme: {
    extend: {
      colors: {
        // `brand` kept as an alias so existing bg-brand/text-brand = Action Blue.
        brand: {
          DEFAULT: "#0066cc",
          dark: "#0051a8",
          light: "#e8f0fe",
          focus: "#0071e3",
          ondark: "#2997ff",
        },
        action: "#0066cc",
        ink: {
          DEFAULT: "#1d1d1f",
          muted: "#6e6e73",
          faint: "#a1a1a6",
        },
        parchment: "#f5f5f7",
        pearl: "#fafafc",
        hairline: "#e0e0e0",
        success: "#1d8a4e",
        warn: "#b25f00",
        danger: "#d1242f",
        tile: {
          DEFAULT: "#272729",
          2: "#2a2a2c",
          3: "#252527",
        },
      },
      borderRadius: {
        apple: "18px",
        pill: "9999px",
      },
      fontFamily: {
        sans: [
          "-apple-system",
          "BlinkMacSystemFont",
          '"SF Pro Text"',
          '"SF Pro Display"',
          "Inter",
          "system-ui",
          "sans-serif",
        ],
      },
      boxShadow: {
        // The single Apple product shadow — used sparingly.
        product: "rgba(0, 0, 0, 0.22) 3px 5px 30px 0",
        card: "0 1px 2px rgba(0,0,0,0.04)",
      },
      maxWidth: {
        content: "1120px",
      },
    },
  },
  plugins: [],
};

export default config;
