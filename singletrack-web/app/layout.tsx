import "./globals.css";
import { Toaster } from "@/components/ui/sonner";
import { MetaPixel } from "@/app/metaPixel";

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="en">
      <body className="antialiased bg-black">
        <MetaPixel />
        {children}
        <Toaster position="top-center" richColors />
      </body>
    </html>
  );
}