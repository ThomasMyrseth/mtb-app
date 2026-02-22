"use client";

import Script from "next/script";
import { useEffect } from "react";
import { usePathname, useSearchParams } from "next/navigation";

declare global {
  interface Window {
    fbq?: (...args: any[]) => void;
    _fbq?: any;
  }
}

const PIXEL_ID = "1472280824470977";

export function MetaPixel() {
  const pathname = usePathname();
  const searchParams = useSearchParams();

  // Track pageviews on SPA route changes
  useEffect(() => {
    if (!window.fbq) return;
    window.fbq("track", "PageView");
  }, [pathname, searchParams]);

  return (
    <>
      {/* Load the library */}
      <Script
        id="fb-pixel-script"
        strategy="afterInteractive"
        src="https://connect.facebook.net/en_US/fbevents.js"
      />

      {/* Init once */}
      <Script id="fb-pixel-init" strategy="afterInteractive">
        {`
          window.fbq = window.fbq || function() {
            (window.fbq.callMethod ? window.fbq.callMethod : window.fbq.queue.push).apply(window.fbq, arguments);
          };
          window.fbq.queue = window.fbq.queue || [];
          window.fbq.loaded = true;
          window.fbq.version = '2.0';

          window.fbq('init', '${PIXEL_ID}');
          window.fbq('track', 'PageView');
        `}
      </Script>

      <noscript>
        <img
          height="1"
          width="1"
          style={{ display: "none" }}
          src={`https://www.facebook.com/tr?id=${PIXEL_ID}&ev=PageView&noscript=1`}
          alt=""
        />
      </noscript>
    </>
  );
}