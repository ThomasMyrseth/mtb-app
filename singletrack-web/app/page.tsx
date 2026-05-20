"use client";

import { useEffect, useState } from "react";
import { DitherShader } from "@/components/ui/dither-shader";
import { AnimatedTestimonials } from "@/components/ui/animated-testimonials";
import { WaitlistForm } from "@/components/WaitlistForm";
import { motion } from "framer-motion";
import { customEvent } from "@/lib/fpixel";

const MOUNTAIN_IMAGE = "https://images.unsplash.com/photo-1464822759023-fed622ff2c3b?auto=format&fit=crop&q=80&w=3540";

const testimonials = [
  {
    quote: "Strava is made for runners, not bikers. Lets change that.",
    name: "By mountainbikers, for mountainbikers",
    designation: "The strava killer",
    src: "bike1.jpg",
  },
  {
    quote: "Find real mountainbike trails mapped by real riders. No more driving 2 hours to a trail and finding out it's a hike-only trail.",
    name: "Find real trails",
    designation: "No more hike-only trails",
    src: "bike2.jpg",
  },
  {
    quote: "Share your rides with friends, compete on segments, and get faster.",
    name: "Compete & grow",
    designation: "Get faster together",
    src: "bike3.jpg",
  },
];

export default function LandingPage() {
  const [pixelSize, setPixelSize] = useState(1);

  useEffect(() => {
    const startTime = Date.now();
    let rafId : number;

    const animate = () => {
      const elapsed = (Date.now() - startTime) / 1000;

      // stop after 5 seconds
      if (elapsed >= 5) return;

      const value = 3 + Math.sin((elapsed * 2 * Math.PI) / 10) * 2;
      setPixelSize(value);

      rafId = requestAnimationFrame(animate);
    };

    rafId = requestAnimationFrame(animate);

    return () => cancelAnimationFrame(rafId);
  }, []);

  return (
    <main className="min-h-screen bg-black text-white selection:bg-orange-500/30 overflow-x-hidden">
      {/* Hero Section with Oscillating Dither Shader */}
      <section className="relative h-screen flex flex-col items-center justify-center pt-20 px-4">
        <div className="absolute inset-0 z-0">
          <DitherShader 
            src={MOUNTAIN_IMAGE}
            gridSize={pixelSize}
            pixelRatio={1}
            colorMode="custom"
            customPalette={["#000000", "#f97316", "#be123c", "#ffffff"]}
            brightness={0.1}
            contrast={1.2}
            className="opacity-60"
          />
          <div className="absolute inset-0 bg-gradient-to-b from-black/20 via-black/40 to-black" />
        </div>

        <div className="flex flex-col items-center justify-center  m-4 p-4 z-10 text-center space-y-6 max-w-4xl ">
          <motion.div
            initial={{ opacity: 0, scale: 0.9 }}
            animate={{ opacity: 1, scale: 1 }}
            transition={{ duration: 1.2, ease: "easeOut" }}
          >
            <h1 className="text-4xl sm:text-6xl md:text-9xl font-black tracking-tighter bg-clip-text text-transparent bg-gradient-to-b from-white to-white/40 mb-4">
              SINGLETRACK
            </h1>
            <p className="text-xl md:text-2xl font-medium text-orange-500 uppercase tracking-[0.2em]">
              The Next Evolution of Riding
            </p>
          </motion.div>
          
          <motion.p
            initial={{ opacity: 0, y: 20 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ delay: 0.5, duration: 1 }}
            className="text-lg md:text-xl text-neutral-400 max-w-2xl mx-auto leading-relaxed"
          >
            User generated maps - no more fake trails. Real-time analytics. Community driven.
            Experience your trails like never before.
          </motion.p>

          <motion.div
            initial={{ opacity: 0, y: 20 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ delay: 0.8, duration: 1 }}
          >
            <a
              href="https://apps.apple.com/us/app/singletrack-mtb/id6757099859"
              target="_blank"
              rel="noopener noreferrer"
              onClick={() => customEvent("download-from-app-store")}
            >
              {/* eslint-disable-next-line @next/next/no-img-element */}
              <img
                src="https://developer.apple.com/assets/elements/badges/download-on-the-app-store.svg"
                alt="Download on the App Store"
                className="h-14 mx-auto hover:opacity-80 transition-opacity"
              />
            </a>
          </motion.div>
        </div>
        
        <div className="absolute bottom-10 left-1/2 -translate-x-1/2 flex flex-col items-center gap-2 text-neutral-500 animate-bounce">
          <span className="text-xs font-bold uppercase tracking-widest">Scroll to explore</span>
          <div className="w-px h-12 bg-gradient-to-b from-orange-500 to-transparent" />
        </div>
      </section>

      {/* Waitlist Section - Under the pixel images (Dither section is above) */}
      <section className="py-32 bg-gradient-to-t from-orange-950/20 to-transparent">
        <div className="container mx-auto px-4 text-center">
          <div className="mb-20">
            <WaitlistForm />
          </div>
        </div>
      </section>

      {/* Testimonials Section */}
      <section className="py-32 relative">
        <div className="container mx-auto">
          <div className="text-center mb-16">
            <h2 className="text-4xl md:text-6xl font-bold tracking-tight mb-4">
              Rider Feedback
            </h2>
            <div className="w-20 h-1.5 bg-orange-500 mx-auto rounded-full" />
          </div>
          <AnimatedTestimonials testimonials={testimonials} autoplay={true} />
        </div>
        <p className="text-center text-neutral-500 text-sm font-medium">
          &copy; {new Date().getFullYear()} Singletrack. All rights reserved.
          <span className="mx-2">|</span>
          <a href="/privacy" className="hover:text-neutral-300 transition-colors">
            Privacy Policy
          </a>
        </p>
      </section>

    </main>
  );
}
