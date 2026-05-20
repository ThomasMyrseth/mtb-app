declare global {
  interface Window {
    // eslint-disable-next-line @typescript-eslint/no-explicit-any
    fbq?: (...args: any[]) => void;
  }
}

export {};

export const FB_PIXEL_ID =
  process.env.NEXT_PUBLIC_FACEBOOK_PIXEL_ID ?? "1472280824470977";

export const pageview = () => {
  window.fbq?.("track", "PageView");
};

// https://developers.facebook.com/docs/facebook-pixel/advanced/
export const event = (name: string, options = {}) => {
  window.fbq?.("track", name, options);
};

export const customEvent = (name: string, options = {}) => {
  window.fbq?.("trackCustom", name, options);
};
