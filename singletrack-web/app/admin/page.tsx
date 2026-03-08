"use client";

import { useEffect, useState } from "react";
import Link from "next/link";
import { useAdmin } from "@/components/admin/AdminProvider";
import { Card, CardContent, CardDescription, CardHeader, CardTitle, CardFooter } from "@/components/ui/card";
import { Button } from "@/components/ui/button";
import { Plus, BarChart2, Calendar } from "lucide-react";

export default function AdminDashboard() {
  const { token, logout } = useAdmin();
  const [questionnaires, setQuestionnaires] = useState<any[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");

  useEffect(() => {
    async function fetchQuestionnaires() {
      try {
        const apiUrl = process.env.NEXT_PUBLIC_API_URL || "http://127.0.0.1:8080";
        console.log("API URL:", apiUrl);
        const res = await fetch(`${apiUrl}/admin/questionnaires`, {
          headers: {
            Authorization: `Bearer ${token}`,
          },
        });
        if (res.ok) {
          const data = await res.json();
          setQuestionnaires(data.questionnaires || []);
        } else if (res.status === 401) {
          logout(); // Token invalid
        } else {
          setError("Failed to fetch questionnaires.");
        }
      } catch (err) {
        setError("Network error.");
      } finally {
        setLoading(false);
      }
    }
    
    if (token) {
      fetchQuestionnaires();
    }
  }, [token, logout]);

  if (loading) return <div className="text-zinc-500 animate-pulse">Loading dashboard...</div>;

  return (
    <div className="space-y-8 animate-in fade-in duration-500">
      <div className="flex items-center justify-between">
        <div>
          <h2 className="text-3xl font-bold tracking-tight text-white mb-2">Dashboard</h2>
          <p className="text-zinc-400">Manage your active waitlist surveys and feedback forms.</p>
        </div>
        <Link href="/admin/questionnaires/create">
          <Button className="bg-orange-600 hover:bg-orange-700 text-white gap-2 transition-transform hover:scale-105">
            <Plus size={18} />
            New Questionnaire
          </Button>
        </Link>
      </div>

      {error && (
        <div className="bg-red-500/10 border border-red-500/20 text-red-400 p-4 rounded-lg">
          {error}
        </div>
      )}

      {questionnaires.length === 0 && !loading && !error && (
        <div className="bg-zinc-900 border border-zinc-800 rounded-xl p-12 text-center">
          <FileText className="mx-auto h-12 w-12 text-zinc-600 mb-4" />
          <h3 className="text-xl font-medium text-white mb-2">No questionnaires yet</h3>
          <p className="text-zinc-400 mb-6">Create your first questionnaire to start gathering feedback from the waitlist.</p>
          <Link href="/admin/questionnaires/create">
            <Button variant="outline" className="border-zinc-700 text-zinc-300 hover:bg-zinc-800 hover:text-white">
              Get Started
            </Button>
          </Link>
        </div>
      )}

      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6">
        {questionnaires.map((q) => (
          <Card key={q.id} className="bg-zinc-900 border-zinc-800 transition-all hover:bg-zinc-800/80 hover:shadow-xl hover:-translate-y-1">
            <CardHeader>
              <CardTitle className="text-white line-clamp-1">{q.title}</CardTitle>
              <CardDescription className="text-zinc-400 line-clamp-2 min-h-[40px]">
                {q.description || "No description provided."}
              </CardDescription>
            </CardHeader>
            <CardContent>
              <div className="flex items-center text-sm text-zinc-500 gap-2 font-medium">
                <Calendar size={14} />
                {new Date(q.created_at).toLocaleDateString()}
              </div>
            </CardContent>
            <CardFooter className="pt-4 border-t border-zinc-800/50 flex gap-2">
              <Link href={`/admin/questionnaires/${q.id}/results`} className="flex-1">
                <Button variant="ghost" className="w-full text-orange-500 hover:text-orange-400 hover:bg-orange-500/10 gap-2">
                  <BarChart2 size={16} />
                  Results
                </Button>
              </Link>
              <Link href={`/admin/questionnaires/${q.id}/edit`} className="flex-1">
                <Button variant="ghost" className="w-full text-zinc-400 hover:text-white hover:bg-zinc-800 gap-2">
                  Edit
                </Button>
              </Link>
            </CardFooter>
          </Card>
        ))}
      </div>
    </div>
  );
}

// Just an icon placeholder used above
function FileText(props: any) {
  return (
    <svg
      {...props}
      xmlns="http://www.w3.org/2000/svg"
      width="24"
      height="24"
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      strokeWidth="2"
      strokeLinecap="round"
      strokeLinejoin="round"
    >
      <path d="M14.5 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V7.5L14.5 2z" />
      <polyline points="14 2 14 8 20 8" />
      <line x1="16" x2="8" y1="13" y2="13" />
      <line x1="16" x2="8" y1="17" y2="17" />
      <line x1="10" x2="8" y1="9" y2="9" />
    </svg>
  );
}
