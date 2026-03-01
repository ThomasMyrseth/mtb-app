"use client";

import { useEffect, useState } from "react";
import { useParams, useRouter } from "next/navigation";
import Link from "next/link";
import { useAdmin } from "@/components/admin/AdminProvider";
import { Card, CardContent, CardHeader, CardTitle, CardDescription } from "@/components/ui/card";
import { Button } from "@/components/ui/button";
import { ArrowLeft, Sparkles, Users, MessageSquare } from "lucide-react";
import { BarChart, Bar, XAxis, YAxis, Tooltip, ResponsiveContainer, Cell } from "recharts";

export default function QuestionnaireResults() {
  const { id } = useParams();
  const { token } = useAdmin();
  const router = useRouter();
  
  const [data, setData] = useState<any>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");

  useEffect(() => {
    async function fetchResults() {
      try {
        const apiUrl = process.env.NEXT_PUBLIC_API_URL || "http://127.0.0.1:8080";
        const res = await fetch(`${apiUrl}/admin/questionnaires/${id}/results`, {
          headers: {
            Authorization: `Bearer ${token}`
          }
        });
        if (res.ok) {
          const json = await res.json();
          setData(json);
        } else {
          setError("Failed to fetch results");
        }
      } catch (err: any) {
        setError(err.message || "Network error");
      } finally {
        setLoading(false);
      }
    }
    
    if (token) fetchResults();
  }, [id, token]);

  if (loading) return <div className="text-zinc-500 animate-pulse">Loading results...</div>;

  return (
    <div className="max-w-5xl mx-auto space-y-8 animate-in fade-in duration-500 pb-20">
      <div className="flex items-center gap-4">
        <Link href="/admin">
          <Button variant="ghost" size="icon" className="text-zinc-400 hover:text-white">
            <ArrowLeft size={20} />
          </Button>
        </Link>
        <div>
          <h2 className="text-3xl font-bold tracking-tight text-white mb-2">Questionnaire Results</h2>
          <p className="text-zinc-400">Total Responses: <span className="text-white font-bold">{data?.total_responses || 0}</span></p>
        </div>
      </div>

      {error && (
        <div className="bg-red-500/10 border border-red-500/20 text-red-400 p-4 rounded-lg">
          {error}
        </div>
      )}

      {data?.results?.length === 0 && !loading && !error && (
        <div className="bg-zinc-900 border border-zinc-800 rounded-xl p-12 text-center text-zinc-400">
          No data or questions found for this questionnaire.
        </div>
      )}

      <div className="space-y-8">
        {data?.results?.map((result: any, i: number) => {
          const q = result.question;
          
          return (
            <Card key={q.id} className="bg-zinc-900 border-zinc-800 shadow-xl overflow-hidden">
              <CardHeader className="bg-zinc-800/50 border-b border-zinc-800/80 pb-4">
                <div className="flex justify-between items-start gap-4">
                  <div>
                    <CardDescription className="uppercase tracking-wider font-semibold text-xs text-orange-500 mb-1">
                      {q.type.replace('_', ' ')} • Question {i + 1}
                    </CardDescription>
                    <CardTitle className="text-white text-xl leading-snug">{q.prompt}</CardTitle>
                  </div>
                  <div className="bg-zinc-800 px-3 py-1 rounded-full text-xs font-medium text-zinc-400 border border-zinc-700 whitespace-nowrap">
                    {result.total_answers} Answers
                  </div>
                </div>
              </CardHeader>
              
              <CardContent className="pt-6">
                {(q.type === "multiple_choice" || q.type === "slider") && result.data && result.data.length > 0 && (
                  <div className="h-[300px] w-full mt-4">
                    {q.type === "slider" && (
                      <div className="mb-6 flex items-center justify-between col-span-full">
                         <div className="bg-zinc-800 rounded-lg p-4 border border-zinc-700 w-1/3">
                           <p className="text-sm text-zinc-400 mb-1">Average Score</p>
                           <p className="text-3xl font-bold text-white">{result.average?.toFixed(1) || 0}</p>
                         </div>
                      </div>
                    )}
                    
                    {q.type === "multiple_choice" && (
                      <ResponsiveContainer width="100%" height="100%">
                        <BarChart data={result.data} margin={{ top: 20, right: 30, left: 20, bottom: 50 }}>
                          <XAxis 
                            dataKey={q.type === "slider" ? "value" : "name"} 
                            stroke="#71717a" 
                            fontSize={12} 
                            tickLine={false} 
                            axisLine={false}
                            angle={-45}
                            textAnchor="end"
                          />
                          <YAxis stroke="#71717a" fontSize={12} tickLine={false} axisLine={false} />
                          <Tooltip 
                            cursor={{ fill: '#27272a' }} 
                            contentStyle={{ backgroundColor: '#18181b', borderColor: '#27272a', borderRadius: '8px', color: '#fff' }} 
                          />
                          <Bar dataKey="value" radius={[4, 4, 0, 0]}>
                            {result.data.map((entry: any, index: number) => (
                              <Cell key={`cell-${index}`} fill="#f97316" className="hover:opacity-80 transition-opacity" />
                            ))}
                          </Bar>
                        </BarChart>
                      </ResponsiveContainer>
                    )}
                  </div>
                )}
                
                {q.type === "slider" && result.data && result.data.length > 0 && (
                     <ResponsiveContainer width="100%" height={200}>
                        <BarChart data={result.data}>
                            {/* We just do a simple distribution if we want, or just rely on the average string above. Let's rely on average above. */}
                        </BarChart>
                     </ResponsiveContainer>
                )}

                {(q.type === "multiple_choice" || q.type === "slider") && (!result.data || result.data.length === 0) && (
                  <div className="py-8 text-center text-zinc-500 italic">No responses yet.</div>
                )}

                {q.type === "text" && (
                  <div className="space-y-6">
                    {result.summary && (
                      <div className="bg-orange-500/10 border border-orange-500/20 rounded-xl p-6 relative overflow-hidden">
                        <div className="absolute top-0 right-0 w-32 h-32 bg-orange-500/10 rounded-full blur-3xl -mr-10 -mt-10" />
                        <div className="flex items-center gap-2 mb-3">
                          <Sparkles size={18} className="text-orange-500" />
                          <h4 className="font-bold text-orange-500">AI Summary</h4>
                        </div>
                        <p className="text-zinc-300 leading-relaxed font-medium relative z-10">{result.summary}</p>
                      </div>
                    )}
                    
                    {!result.summary && result.answers && result.answers.length > 0 && (
                      <div className="text-sm text-zinc-400 animate-pulse">Generating AI summary...</div>
                    )}

                    <div className="space-y-3">
                      <h4 className="text-sm font-semibold text-zinc-400 flex items-center gap-2 mt-6">
                        <MessageSquare size={16} /> Recent Responses
                      </h4>
                      <div className="grid gap-3 max-h-[400px] overflow-y-auto pr-2 custom-scrollbar">
                        {result.answers?.map((ans: string, idx: number) => (
                          <div key={idx} className="bg-zinc-800 border border-zinc-700/50 p-4 rounded-lg text-zinc-300">
                            {ans}
                          </div>
                        ))}
                        {(!result.answers || result.answers.length === 0) && (
                          <div className="py-8 text-center text-zinc-500 italic">No text responses yet.</div>
                        )}
                      </div>
                    </div>
                  </div>
                )}
                
                {q.type === "image" && (
                  <div className="py-8 text-center text-zinc-500">
                     <p>This is an image prompt question. No results visualization applied yet.</p>
                  </div>
                )}
              </CardContent>
            </Card>
          );
        })}
      </div>
    </div>
  );
}
