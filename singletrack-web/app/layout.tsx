import "./globals.css";
import { Suspense } from "react";
import { Toaster } from "@/components/ui/sonner";
import { MetaPixel } from "@/app/metaPixel";

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="en">
      <body className="antialiased bg-black">
        <Suspense fallback={null}>
          <MetaPixel />
        </Suspense>
        {children}
        <Toaster position="top-center" richColors />
      </body>
    </html>
  );
}