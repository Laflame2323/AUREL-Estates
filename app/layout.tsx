import "./globals.css";
import type { Metadata } from "next";

export const metadata: Metadata = {
  title: "AUREL Estates | Exceptional Property, Thoughtfully Found",
  description: "Discover exceptional homes and investment properties in Jos, Nigeria.",
};

export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) {
  return <html lang="en"><body>{children}</body></html>;
}
