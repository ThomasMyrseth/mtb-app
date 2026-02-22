"use client";

import { useState } from "react";
import { supabase } from "@/lib/supabase";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { toast } from "sonner";
import { motion } from "framer-motion";

export function WaitlistForm() {
  const [email, setEmail] = useState("");
  const [loading, setLoading] = useState(false);

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!email) return;

    setLoading(true);
    try {
      const { error } = await supabase
        .from("waitlist")
        .insert([{ email }]);

      if (error) {
        if (error.code === "23505") {
          toast.info("You're already on the waitlist!");
        } else {
          toast.error("Something went wrong. Please try again.");
          console.error(error);
        }
      } else {
        toast.success("Welcome to Singletrack! We'll keep you posted.");
        setEmail("");
        // Fire Meta Pixel CompleteRegistration event
        if (typeof window !== "undefined" && (window as unknown as { fbq?: (...args: unknown[]) => void }).fbq) {
          (window as unknown as { fbq: (...args: unknown[]) => void }).fbq("track", "CompleteRegistration");
        }
      }
    } catch (err) {
      toast.error("An unexpected error occurred.");
      console.error(err);
    } finally {
      setLoading(false);
    }
  };

  return (
    <motion.div
      initial={{ opacity: 0, y: 20 }}
      whileInView={{ opacity: 1, y: 0 }}
      transition={{ duration: 0.8 }}
      className="w-full max-w-md mx-auto p-8 rounded-[40px] bg-white/10 backdrop-blur-xl border border-white/20 shadow-2xl"
    >
      <h2 className="text-3xl font-bold text-center mb-6 text-white tracking-tight">
        Join the Waitlist
      </h2>
      <p className="text-center mb-6">
        We're still in beta, and need early adopters to test our app before the public launch. You're a pioneer shaping the future of mountain biking!
      </p>
      <form onSubmit={handleSubmit} className="space-y-4">
        <Input
          type="email"
          placeholder="Enter your email"
          value={email}
          onChange={(e) => setEmail(e.target.value)}
          required
          className="h-14 px-6 rounded-3xl bg-white/5 border-white/10 text-white placeholder:text-white/40 focus:ring-2 focus:ring-orange-500 transition-all text-lg"
        />
        <Button
          type="submit"
          disabled={loading}
          className="w-full h-14 rounded-3xl bg-gradient-to-r from-orange-500 to-rose-500 hover:from-orange-600 hover:to-rose-600 text-white font-bold text-lg shadow-lg hover:shadow-orange-500/25 transition-all disabled:opacity-50"
        >
          {loading ? "Adding you..." : "Get Early Access"}
        </Button>
      </form>
    </motion.div>
  );
}
