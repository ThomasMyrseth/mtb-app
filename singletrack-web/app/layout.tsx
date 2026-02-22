import "./globals.css";
import { Toaster } from "@/components/ui/sonner";
import FacebookPixel from "@/components/FacebookPixel";

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="en">
      <body className="antialiased bg-black">
        <FacebookPixel />
        {children}
        <Toaster position="top-center" richColors />
      </body>
    </html>
  );
}