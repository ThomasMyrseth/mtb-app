"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { AdminProvider, useAdmin } from "@/components/admin/AdminProvider";
import { LayoutDashboard, FileText, Send, LogOut } from "lucide-react";

function Sidebar() {
  const pathname = usePathname();
  const { logout } = useAdmin();

  const links = [
    { href: "/admin", label: "Dashboard", icon: LayoutDashboard },
    { href: "/admin/questionnaires/create", label: "Create Questionnaire", icon: FileText },
    { href: "/admin/send", label: "Email Campaign", icon: Send },
  ];

  return (
    <aside className="w-64 border-r border-zinc-800 bg-zinc-950 min-h-screen p-4 flex flex-col">
      <div className="mb-8 px-4">
        <h1 className="text-xl font-bold text-white tracking-tight">Singletrack Admin</h1>
      </div>
      <nav className="flex-1 space-y-2">
        {links.map((link) => {
          const isActive = pathname === link.href || (link.href !== "/admin" && pathname.startsWith(link.href));
          const Icon = link.icon;
          return (
            <Link
              key={link.href}
              href={link.href}
              className={`flex items-center gap-3 rounded-lg px-4 py-3 transition-colors ${
                isActive
                  ? "bg-zinc-800 text-orange-500 font-medium"
                  : "text-zinc-400 hover:bg-zinc-900 hover:text-white"
              }`}
            >
              <Icon size={20} />
              {link.label}
            </Link>
          );
        })}
      </nav>
      <button
        onClick={logout}
        className="flex items-center gap-3 rounded-lg px-4 py-3 text-zinc-400 hover:bg-zinc-900 hover:text-red-400 transition-colors text-left"
      >
        <LogOut size={20} />
        Log out
      </button>
    </aside>
  );
}

export default function AdminLayout({ children }: { readonly children: React.ReactNode }) {
  return (
    <AdminProvider>
      <div className="flex min-h-screen bg-zinc-950 text-white font-sans">
        <Sidebar />
        <main className="flex-1 p-8 overflow-auto">
          {children}
        </main>
      </div>
    </AdminProvider>
  );
}
