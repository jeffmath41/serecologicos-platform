import type { Metadata } from "next";
import { connection } from "next/server";
import type { ReactNode } from "react";
import "./globals.css";

export const metadata: Metadata = {
  title: "SERECOLÓGICOS",
  description: "Plataforma privada de gestión del proyecto UBT El Tunal",
  robots: { index: false, follow: false },
};

export default async function RootLayout({ children }: { children: ReactNode }) {
  // Nonce-based CSP requires every page to render per request (no static HTML without nonce).
  await connection();
  return (
    <html lang="es">
      <body>{children}</body>
    </html>
  );
}
