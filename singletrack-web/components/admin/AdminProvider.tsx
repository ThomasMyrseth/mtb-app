"use client";

import { createContext, useContext, useEffect, useState } from "react";
import { useRouter } from "next/navigation";
import { Input } from "@/components/ui/input";
import { Button } from "@/components/ui/button";

interface AdminContextType {
  token: string | null;
  setToken: (token: string | null) => void;
  logout: () => void;
}

const AdminContext = createContext<AdminContextType | undefined>(undefined);

export function AdminProvider({ children }: { readonly children: React.ReactNode }) {
  const [token, setTokenState] = useState<string | null>(null);
  const [isLoaded, setIsLoaded] = useState(false);
  const [inputToken, setInputToken] = useState("");

  useEffect(() => {
    const stored = localStorage.getItem("adminToken");
    if (stored) setTokenState(stored);
    setIsLoaded(true);
  }, []);

  const setToken = (newToken: string | null) => {
    if (newToken) {
      localStorage.setItem("adminToken", newToken);
    } else {
      localStorage.removeItem("adminToken");
    }
    setTokenState(newToken);
  };

  const logout = () => {
    setToken(null);
  };

  if (!isLoaded) return null; // or a loader

  // Basic login screen if no token
  if (!token) {
    return (
      <div className="flex min-h-screen items-center justify-center bg-zinc-950 text-white">
        <div className="w-full max-w-sm rounded-xl border border-zinc-800 bg-zinc-900 p-8 shadow-2xl">
          <h2 className="mb-6 text-center text-2xl font-bold">Admin Login</h2>
          <form
            onSubmit={(e) => {
              e.preventDefault();
              setToken(inputToken);
            }}
            className="flex flex-col gap-4"
          >
            <Input
              type="password"
              placeholder="Admin Password"
              value={inputToken}
              onChange={(e) => setInputToken(e.target.value)}
              className="bg-zinc-800 border-zinc-700 text-white placeholder-zinc-400 focus:border-orange-500 focus:ring-orange-500"
            />
            <Button
              type="submit"
              className="w-full bg-orange-600 hover:bg-orange-700 text-white transition-colors"
            >
              Sign In
            </Button>
          </form>
        </div>
      </div>
    );
  }

  return (
    <AdminContext.Provider value={{ token, setToken, logout }}>
      {children}
    </AdminContext.Provider>
  );
}

export function useAdmin() {
  const context = useContext(AdminContext);
  if (!context) {
    throw new Error("useAdmin must be used within an AdminProvider");
  }
  return context;
}
