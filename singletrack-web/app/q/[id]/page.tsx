"use client";

import { useEffect, useState } from "react";
import { useParams, useSearchParams } from "next/navigation";
import { Card, CardContent, CardHeader, CardTitle, CardDescription, CardFooter } from "@/components/ui/card";
import { Input } from "@/components/ui/input";
import { Button } from "@/components/ui/button";
import { Textarea } from "@/components/ui/textarea";
import { Slider } from "@/components/ui/slider";
import { Label } from "@/components/ui/label";
import { CheckCircle2, ChevronRight, Loader2 } from "lucide-react";

export default function PublicQuestionnaire() {
  const { id } = useParams();
  const searchParams = useSearchParams();
  const uid = searchParams.get("uid");
  
  const [data, setData] = useState<any>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");
  
  const [answers, setAnswers] = useState<Record<string, any>>({});
  const [submitting, setSubmitting] = useState(false);
  const [success, setSuccess] = useState(false);

  useEffect(() => {
    async function fetchQuestionnaire() {
      try {
        const apiUrl = process.env.NEXT_PUBLIC_API_URL || "http://127.0.0.1:8080";
        const res = await fetch(`${apiUrl}/questionnaires/${id}`);
        if (res.ok) {
          const json = await res.json();
          setData(json);
        } else {
          setError("Questionnaire not found or inactive.");
        }
      } catch (err: any) {
        setError("Network error loading questionnaire.");
      } finally {
        setLoading(false);
      }
    }
    
    if (id) fetchQuestionnaire();
  }, [id]);

  const handleUpdateAnswer = (qId: string, value: any) => {
    setAnswers(prev => ({
      ...prev,
      [qId]: value
    }));
  };

  const toggleMultiAnswer = (qId: string, option: string) => {
    setAnswers(prev => {
      const current: string[] = Array.isArray(prev[qId]) ? prev[qId] : [];
      const next = current.includes(option)
        ? current.filter(o => o !== option)
        : [...current, option];
      return { ...prev, [qId]: next };
    });
  };

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!uid) {
      setError("Missing user identification in URL. Please use the exact link from your email.");
      return;
    }

    setSubmitting(true);
    setError("");

    try {
      const apiUrl = process.env.NEXT_PUBLIC_API_URL || "http://127.0.0.1:8080";
      const formattedAnswers: Record<string, any> = {};

      // Validate required questions
      for (const q of data.questions) {
        if (q.metadata?.optional) continue;
        const val = answers[q.id];
        if (q.type === 'multiple_choice' && q.metadata?.allow_multiple) {
          if (!Array.isArray(val) || val.length === 0) {
            setError("Please answer all required questions.");
            setSubmitting(false);
            return;
          }
        }
      }
      
      data.questions.forEach((q: any) => {
        const val = answers[q.id];
        // Skip unanswered optional questions
        if (val === undefined || val === null || val === "") {
          if (q.metadata?.optional) return;
        }
        if (val === undefined) return;

        if (q.type === 'multiple_choice') {
          const arr = Array.isArray(val) ? val : [val];
          formattedAnswers[q.id] = { text_value: null, numeric_value: null, array_value: arr };
        } else {
          formattedAnswers[q.id] = {
            text_value: q.type === 'text' ? val : null,
            numeric_value: q.type === 'slider' ? val : null,
            array_value: null,
          };
        }
      });

      const res = await fetch(`${apiUrl}/questionnaires/${id}/responses`, {
        method: "POST",
        headers: {
          "Content-Type": "application/json"
        },
        body: JSON.stringify({
          waitlist_id: uid,
          answers: formattedAnswers
        })
      });

      if (!res.ok) {
        const errJson = await res.json();
        throw new Error(errJson.error || "Failed to submit");
      }
      
      setSuccess(true);
    } catch (err: any) {
      setError(err.message || "An error occurred.");
    } finally {
      setSubmitting(false);
    }
  };

  if (loading) {
    return (
      <div className="flex min-h-screen items-center justify-center bg-zinc-950 text-orange-500">
        <Loader2 className="animate-spin w-12 h-12" />
      </div>
    );
  }

  if (success) {
    return (
      <div className="min-h-screen flex items-center justify-center bg-zinc-950 p-4">
        <Card className="w-full max-w-lg bg-zinc-900 border-zinc-800 text-center py-12">
          <CardContent className="space-y-6">
            <div className="mx-auto w-24 h-24 bg-orange-500/10 rounded-full flex items-center justify-center mb-6">
              <CheckCircle2 size={48} className="text-orange-500" />
            </div>
            <h2 className="text-3xl font-bold text-white tracking-tight">Thank You!</h2>
            <p className="text-zinc-400 text-lg">Your feedback helps us build the perfect experience. We've recorded your responses.</p>
          </CardContent>
        </Card>
      </div>
    );
  }

  if (error || !data) {
    return (
      <div className="min-h-screen flex items-center justify-center bg-zinc-950 p-4">
        <div className="w-full max-w-lg bg-red-500/10 border border-red-500/20 text-red-400 p-6 rounded-2xl text-center">
          <p className="font-semibold text-lg mb-2">Oops!</p>
          <p>{error || "Unable to load questionnaire."}</p>
        </div>
      </div>
    );
  }

  const questionnaire = data;
  const questions = data.questions;

  return (
    <div className="min-h-screen bg-zinc-950 py-12 px-4 font-sans text-white">
      <div className="max-w-3xl mx-auto">
        <div className="mb-12 text-center">
          <div className="inline-block px-4 py-1.5 rounded-full bg-zinc-800 text-orange-500 text-sm font-semibold tracking-wider uppercase mb-6 shadow-sm border border-zinc-700/50">
            Singletrack Feedback
          </div>
          <h1 className="text-4xl md:text-5xl font-extrabold tracking-tight mb-4">{questionnaire.title}</h1>
          <p className="text-xl text-zinc-400 max-w-2xl mx-auto leading-relaxed">{questionnaire.description}</p>
        </div>

        <form onSubmit={handleSubmit} className="space-y-8">
          {questions.map((q: any, index: number) => (
            <Card key={q.id} className="bg-zinc-900 border-zinc-800 shadow-2xl overflow-hidden transition-all duration-300 hover:border-zinc-700 relative">
              <div className="absolute top-0 left-0 w-1 h-full bg-orange-500/50" />
              <CardHeader className="pb-4">
                <span className="text-orange-500 font-bold text-sm tracking-wider uppercase mb-2 block">Question {index + 1}</span>
                <CardTitle className="text-xl leading-relaxed text-white flex items-start gap-3">
                  {q.prompt}
                  {q.metadata?.optional && (
                    <span className="text-xs font-normal text-zinc-500 border border-zinc-700 rounded-full px-2 py-0.5 mt-1 whitespace-nowrap flex-shrink-0">Optional</span>
                  )}
                </CardTitle>
                
                {q.type === 'image' && q.metadata?.image_url && (
                  <div className="mt-6 rounded-xl overflow-hidden border border-zinc-800 shadow-lg">
                    {/* eslint-disable-next-line @next/next/no-img-element */}
                    <img src={q.metadata.image_url} alt="Question context" className="w-full h-auto object-cover max-h-[400px]" />
                  </div>
                )}
              </CardHeader>
              
              <CardContent className="pt-2 pb-8">
                {q.type === "text" && (
                  <Textarea
                     placeholder="Type your answer here..."
                     className="min-h-[120px] bg-zinc-800/50 border-zinc-700 text-white focus:bg-zinc-800 focus:border-orange-500 transition-colors resize-y text-lg p-4"
                     value={answers[q.id] || ""}
                     onChange={(e) => handleUpdateAnswer(q.id, e.target.value)}
                     required={!q.metadata?.optional}
                  />
                )}

                {q.type === "multiple_choice" && (
                  <div className="space-y-3 mt-4">
                    {q.metadata?.allow_multiple && (
                      <p className="text-sm text-zinc-500 italic">Select all that apply</p>
                    )}
                    {q.metadata?.options?.map((opt: string, i: number) => {
                      const isMulti = !!q.metadata?.allow_multiple;
                      const selected = isMulti
                        ? (Array.isArray(answers[q.id]) && answers[q.id].includes(opt))
                        : answers[q.id] === opt;

                      return (
                        <label
                          key={i}
                          className={`flex items-center gap-4 p-4 rounded-xl border cursor-pointer transition-all duration-200 ${
                            selected
                              ? "bg-orange-500/10 border-orange-500 shadow-[0_0_15px_rgba(249,115,22,0.1)]"
                              : "bg-zinc-800/30 border-zinc-700/50 hover:bg-zinc-800 hover:border-zinc-600"
                          }`}
                        >
                          {/* Visual indicator: rounded for radio, square for checkbox */}
                          <div className={`w-5 h-5 border-2 flex items-center justify-center transition-colors flex-shrink-0 ${
                            isMulti ? "rounded" : "rounded-full"
                          } ${
                            selected ? "border-orange-500" : "border-zinc-500"
                          }`}>
                            {selected && (
                              isMulti
                                ? <svg width="10" height="8" viewBox="0 0 10 8" fill="none"><path d="M1 4L3.5 6.5L9 1" stroke="#f97316" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round"/></svg>
                                : <div className="w-2.5 h-2.5 bg-orange-500 rounded-full" />
                            )}
                          </div>
                          {isMulti ? (
                            <input
                              type="checkbox"
                              value={opt}
                              checked={selected}
                              onChange={() => toggleMultiAnswer(q.id, opt)}
                              className="hidden"
                            />
                          ) : (
                            <input
                              type="radio"
                              name={q.id}
                              value={opt}
                              checked={selected}
                              onChange={(e) => handleUpdateAnswer(q.id, e.target.value)}
                              className="hidden"
                              required={!q.metadata?.optional}
                            />
                          )}
                          <span className={`text-lg font-medium ${selected ? "text-orange-50" : "text-zinc-300"}`}>
                            {opt}
                          </span>
                        </label>
                      );
                    })}
                  </div>
                )}

                {q.type === "slider" && (
                  <div className="pt-10 pb-6 px-4">
                     <div className="bg-zinc-800/50 px-6 py-8 rounded-2xl border border-zinc-700/50">
                        <Slider
                          min={q.metadata?.min ?? 0}
                          max={q.metadata?.max ?? 10}
                          step={1}
                          value={answers[q.id] !== undefined ? [answers[q.id]] : [(q.metadata?.max ?? 10) / 2]}
                          onValueChange={(val) => handleUpdateAnswer(q.id, val[0])}
                          className="py-4"
                        />
                        <div className="flex justify-between mt-6 text-sm font-semibold text-zinc-400">
                          <span className="bg-zinc-800 px-3 py-1 rounded-md border border-zinc-700">{q.metadata?.min ?? 0}</span>
                          <span className="text-orange-500 text-2xl px-4 py-1.5 bg-orange-500/10 rounded-lg border border-orange-500/20 shadow-inner">
                            {answers[q.id] !== undefined ? answers[q.id] : (q.metadata?.max ?? 10) / 2}
                          </span>
                          <span className="bg-zinc-800 px-3 py-1 rounded-md border border-zinc-700">{q.metadata?.max ?? 10}</span>
                        </div>
                     </div>
                  </div>
                )}
                
                {q.type === "image" && (
                   <div className="bg-zinc-800/30 rounded-xl p-6 border border-zinc-700/50 text-center">
                     <p className="text-zinc-400 font-medium tracking-wide">Take a moment to review the image above.</p>
                     <div className="mt-4 flex justify-center">
                       <label className={`flex items-center gap-3 px-6 py-3 rounded-full cursor-pointer transition-all ${
                         answers[q.id] === "reviewed" ? "bg-orange-500/20 text-orange-400 border border-orange-500/30" : "bg-zinc-800 text-zinc-300 border border-zinc-700 hover:bg-zinc-700"
                       }`}>
                         <input 
                           type="checkbox"
                           className="hidden"
                           checked={answers[q.id] === "reviewed"}
                           onChange={(e) => handleUpdateAnswer(q.id, e.target.checked ? "reviewed" : undefined)}
                           required
                         />
                         <CheckCircle2 size={18} />
                         <span>I have reviewed the image</span>
                       </label>
                     </div>
                   </div>
                )}
              </CardContent>
            </Card>
          ))}

          <div className="pt-8 text-center pb-20">
            <Button
              type="submit"
              disabled={submitting}
              className="bg-orange-600 hover:bg-orange-500 text-white px-12 h-14 text-xl rounded-full shadow-[0_0_30px_rgba(249,115,22,0.3)] hover:shadow-[0_0_40px_rgba(249,115,22,0.5)] transition-all duration-300 hover:scale-105 gap-3"
            >
              {submitting ? (
                <>
                  <Loader2 className="animate-spin" size={24} />
                  Submitting Form...
                </>
              ) : (
                <>
                  Submit Responses
                  <ChevronRight size={24} />
                </>
              )}
            </Button>
            <p className="text-zinc-500 text-sm mt-6 flex items-center justify-center gap-2">
              <CheckCircle2 size={14} /> Your answers are saved securely.
            </p>
          </div>
        </form>
      </div>
    </div>
  );
}
