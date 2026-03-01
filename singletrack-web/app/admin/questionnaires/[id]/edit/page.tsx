"use client";

import { useEffect, useRef, useState } from "react";
import { useRouter, useParams } from "next/navigation";
import { useAdmin } from "@/components/admin/AdminProvider";
import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card";
import { Input } from "@/components/ui/input";
import { Button } from "@/components/ui/button";
import { Textarea } from "@/components/ui/textarea";
import { Label } from "@/components/ui/label";
import { Trash2, ArrowLeft, Image as ImageIcon, AlignLeft, List, SlidersHorizontal } from "lucide-react";
import Link from "next/link";

interface Question {
  id?: string;
  type: "text" | "multiple_choice" | "slider" | "image";
  prompt: string;
  metadata: any;
  
}

function MultipleChoiceOptionsInput({
  value,
  onChange,
}: {
  value: string[];
  onChange: (options: string[]) => void;
}) {
  const [text, setText] = useState(value?.join(", ") || "");
  const isFocused = useRef(false);

  useEffect(() => {
    // Only sync from parent value when the user is NOT actively typing
    if (!isFocused.current) {
      setText(value?.join(", ") || "");
    }
  }, [value]);

  return (
    <Input
      placeholder="Option 1, Option 2, Option 3"
      value={text}
      onFocus={() => { isFocused.current = true; }}
      onBlur={() => {
        isFocused.current = false;
        // On blur, normalise the display text to match the parsed options
        setText(value?.join(", ") || "");
      }}
      onChange={(e) => {
        setText(e.target.value);
        onChange(e.target.value.split(",").map((s) => s.trim()).filter(Boolean));
      }}
      className="bg-zinc-800 border-zinc-700 text-white"
    />
  );
}

export default function EditQuestionnaire() {
  const { token, logout } = useAdmin();
  const router = useRouter();
  const params = useParams();
  const id = params.id as string;
  
  const [title, setTitle] = useState("");
  const [description, setDescription] = useState("");
  const [questions, setQuestions] = useState<Question[]>([]);
  const [isSubmitting, setIsSubmitting] = useState(false);
  const [isLoading, setIsLoading] = useState(true);
  const [error, setError] = useState("");

  useEffect(() => {
    async function fetchQuestionnaire() {
      try {
        const apiUrl = process.env.NEXT_PUBLIC_API_URL || "http://127.0.0.1:8080";
        const res = await fetch(`${apiUrl}/admin/questionnaires/${id}`, {
          headers: {
            Authorization: `Bearer ${token}`
          }
        });

        if (res.ok) {
          const data = await res.json();
          setTitle(data.questionnaire.title);
          setDescription(data.questionnaire.description || "");
          setQuestions(data.questionnaire.questions || []);
        } else if (res.status === 401) {
          logout();
        } else {
          setError("Failed to load questionnaire.");
        }
      } catch (err) {
        setError("Network error.");
      } finally {
        setIsLoading(false);
      }
    }
    
    if (token && id) {
      fetchQuestionnaire();
    }
  }, [id, token, logout]);

  const addQuestion = (type: Question["type"]) => {
    setQuestions([...questions, { type, prompt: "", metadata: {} }]);
  };

  const updateQuestion = (index: number, updates: Partial<Question>) => {
    const newQuestions = [...questions];
    newQuestions[index] = { ...newQuestions[index], ...updates };
    setQuestions(newQuestions);
  };

  const removeQuestion = (index: number) => {
    const newQuestions = [...questions];
    newQuestions.splice(index, 1);
    setQuestions(newQuestions);
  };

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!title || questions.length === 0) {
      setError("Please provide a title and at least one question.");
      return;
    }

    // Validate questions
    for (const q of questions) {
      if (!q.prompt) {
        setError("All questions must have a prompt/question text.");
        return;
      }
      if (q.type === "multiple_choice" && (!q.metadata.options || q.metadata.options.length < 2)) {
        setError("Multiple choice questions must have at least 2 options.");
        return;
      }
    }

    setIsSubmitting(true);
    setError("");

    try {
      const apiUrl = process.env.NEXT_PUBLIC_API_URL || "http://127.0.0.1:8080";
      const res = await fetch(`${apiUrl}/admin/questionnaires/${id}`, {
        method: "PUT",
        headers: {
          "Content-Type": "application/json",
          Authorization: `Bearer ${token}`
        },
        body: JSON.stringify({
          title,
          description,
          questions
        })
      });

      if (!res.ok) throw new Error("Failed to update questionnaire");
      
      router.push(`/admin`);
    } catch (err: any) {
      setError(err.message || "An error occurred.");
      setIsSubmitting(false);
    }
  };

  if (isLoading) return <div className="text-zinc-500 animate-pulse">Loading questionnaire...</div>;

  return (
    <div className="max-w-3xl mx-auto space-y-8 animate-in fade-in duration-500 pb-20">
      <div className="flex items-center gap-4">
        <Link href="/admin">
          <Button variant="ghost" size="icon" className="text-zinc-400 hover:text-white">
            <ArrowLeft size={20} />
          </Button>
        </Link>
        <div>
          <h2 className="text-3xl font-bold tracking-tight text-white">Edit Questionnaire</h2>
        </div>
      </div>

      {error && (
        <div className="bg-red-500/10 border border-red-500/20 text-red-400 p-4 rounded-lg">
          {error}
        </div>
      )}

      <form onSubmit={handleSubmit} className="space-y-8">
        <Card className="bg-zinc-900 border-zinc-800">
          <CardHeader>
            <CardTitle className="text-white">Basic Details</CardTitle>
          </CardHeader>
          <CardContent className="space-y-4">
            <div className="space-y-2">
              <Label htmlFor="title" className="text-zinc-300">Title</Label>
              <Input
                id="title"
                placeholder="e.g. Q3 Beta Feedback"
                value={title}
                onChange={(e) => setTitle(e.target.value)}
                className="bg-zinc-800 border-zinc-700 text-white placeholder:text-zinc-500"
              />
            </div>
            <div className="space-y-2">
              <Label htmlFor="description" className="text-zinc-300">Description (Optional)</Label>
              <Textarea
                id="description"
                placeholder="Briefly describe what this questionnaire is for."
                value={description}
                onChange={(e) => setDescription(e.target.value)}
                className="bg-zinc-800 border-zinc-700 text-white min-h-[100px] placeholder:text-zinc-500"
              />
            </div>
          </CardContent>
        </Card>

        <div className="space-y-4">
          <div className="flex items-center justify-between">
            <h3 className="text-xl font-bold text-white">Questions</h3>
          </div>

          {questions.map((q, i) => (
            <Card key={i} className="bg-zinc-900 border-zinc-800 relative">
              <Button
                type="button"
                variant="ghost"
                size="icon"
                onClick={() => removeQuestion(i)}
                className="absolute top-2 right-2 text-zinc-500 hover:text-red-400 hover:bg-zinc-800"
              >
                <Trash2 size={18} />
              </Button>
              <CardContent className="pt-8 space-y-4">
                <div className="flex items-center gap-4">
                  <div className="bg-zinc-800 p-2 rounded-lg text-orange-500">
                    {q.type === 'text' && <AlignLeft size={20} />}
                    {q.type === 'multiple_choice' && <List size={20} />}
                    {q.type === 'slider' && <SlidersHorizontal size={20} />}
                    {q.type === 'image' && <ImageIcon size={20} />}
                  </div>
                  <div className="flex-1">
                    <Label className="text-zinc-400 mb-1 block">
                      {q.type === 'image' ? 'Image URL or Prompt containing an image' : 'Question Prompt'}
                    </Label>
                    <Input
                      placeholder="What is your question?"
                      value={q.prompt}
                      onChange={(e) => updateQuestion(i, { prompt: e.target.value })}
                      className="bg-zinc-800 border-zinc-700 text-white font-medium text-lg"
                    />
                    <button
                      type="button"
                      onClick={() => updateQuestion(i, { metadata: { ...q.metadata, optional: !q.metadata.optional } })}
                      className={`mt-2 flex items-center gap-2 text-xs px-2.5 py-1 rounded-full border transition-colors ${
                        q.metadata.optional
                          ? "bg-zinc-700/50 border-zinc-600 text-zinc-300"
                          : "bg-zinc-800 border-zinc-700 text-zinc-500 hover:text-zinc-300"
                      }`}
                    >
                      <span className={`w-3 h-3 rounded-full border-2 flex-shrink-0 transition-colors ${
                        q.metadata.optional ? "border-zinc-400 bg-zinc-400" : "border-zinc-600"
                      }`} />
                      Optional
                    </button>
                  </div>
                </div>

                {q.type === "multiple_choice" && (
                  <div className="pl-14 space-y-3 pt-2">
                    <Label className="text-zinc-400 text-sm">Options (comma separated)</Label>
                    <MultipleChoiceOptionsInput
                      value={q.metadata.options || []}
                      onChange={(opts) => updateQuestion(i, { metadata: { ...q.metadata, options: opts } })}
                    />
                    <button
                      type="button"
                      onClick={() => updateQuestion(i, { metadata: { ...q.metadata, allow_multiple: !q.metadata.allow_multiple } })}
                      className={`flex items-center gap-2 text-sm px-3 py-1.5 rounded-full border transition-colors ${
                        q.metadata.allow_multiple
                          ? "bg-orange-500/15 border-orange-500/40 text-orange-400"
                          : "bg-zinc-800 border-zinc-700 text-zinc-400 hover:text-zinc-200"
                      }`}
                    >
                      <span className={`w-3.5 h-3.5 rounded border-2 flex items-center justify-center transition-colors ${
                        q.metadata.allow_multiple ? "border-orange-500 bg-orange-500" : "border-zinc-500"
                      }`}>
                        {q.metadata.allow_multiple && <span className="w-1.5 h-1.5 bg-white rounded-sm" />}
                      </span>
                      Allow multiple answers
                    </button>
                  </div>
                )}
                
                {q.type === "slider" && (
                  <div className="pl-14 grid grid-cols-2 gap-4 pt-2">
                    <div>
                      <Label className="text-zinc-400 text-sm">Min Value</Label>
                      <Input
                        type="number"
                        placeholder="0"
                        value={q.metadata.min ?? 0}
                        onChange={(e) => updateQuestion(i, { metadata: { ...q.metadata, min: Number(e.target.value) } })}
                        className="bg-zinc-800 border-zinc-700 text-white"
                      />
                    </div>
                    <div>
                      <Label className="text-zinc-400 text-sm">Max Value</Label>
                      <Input
                        type="number"
                        placeholder="10"
                        value={q.metadata.max ?? 10}
                        onChange={(e) => updateQuestion(i, { metadata: { ...q.metadata, max: Number(e.target.value) } })}
                        className="bg-zinc-800 border-zinc-700 text-white"
                      />
                    </div>
                  </div>
                )}

                {q.type === "image" && (
                  <div className="pl-14 pt-2">
                     <Label className="text-zinc-400 text-sm">Image URL (to display with the question)</Label>
                     <Input
                        placeholder="https://..."
                        value={q.metadata.image_url || ""}
                        onChange={(e) => updateQuestion(i, { metadata: { ...q.metadata, image_url: e.target.value } })}
                        className="bg-zinc-800 border-zinc-700 text-white"
                      />
                  </div>
                )}
              </CardContent>
            </Card>
          ))}

          <div className="grid grid-cols-2 md:grid-cols-4 gap-4 pt-4">
            <Button type="button" variant="outline" onClick={() => addQuestion("text")} className="border-zinc-700 text-zinc-300 hover:bg-zinc-800 hover:text-white border-dashed h-20 flex-col gap-2">
              <AlignLeft size={20} /> Add Text
            </Button>
            <Button type="button" variant="outline" onClick={() => addQuestion("multiple_choice")} className="border-zinc-700 text-zinc-300 hover:bg-zinc-800 hover:text-white border-dashed h-20 flex-col gap-2">
              <List size={20} /> Add Multiple Choice
            </Button>
            <Button type="button" variant="outline" onClick={() => addQuestion("slider")} className="border-zinc-700 text-zinc-300 hover:bg-zinc-800 hover:text-white border-dashed h-20 flex-col gap-2">
              <SlidersHorizontal size={20} /> Add Slider
            </Button>
            <Button type="button" variant="outline" onClick={() => addQuestion("image")} className="border-zinc-700 text-zinc-300 hover:bg-zinc-800 hover:text-white border-dashed h-20 flex-col gap-2">
              <ImageIcon size={20} /> Add Image Query
            </Button>
          </div>
        </div>

        <div className="pt-6 border-t border-zinc-800 flex justify-end">
          <Button
            type="submit"
            disabled={isSubmitting}
            className="bg-orange-600 hover:bg-orange-700 text-white px-8 transition-transform hover:scale-105"
          >
            {isSubmitting ? "Saving..." : "Save Changes"}
          </Button>
        </div>
      </form>
    </div>
  );
}
