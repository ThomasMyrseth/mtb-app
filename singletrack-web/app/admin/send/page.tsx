"use client";

import { useEffect, useState } from "react";
import Link from "next/link";
import { useAdmin } from "@/components/admin/AdminProvider";
import { Card, CardContent, CardHeader, CardTitle, CardDescription } from "@/components/ui/card";
import { Input } from "@/components/ui/input";
import { Button } from "@/components/ui/button";
import { Label } from "@/components/ui/label";
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from "@/components/ui/select";
import { Slider } from "@/components/ui/slider";
import { Textarea } from "@/components/ui/textarea";
import { ArrowLeft, Send } from "lucide-react";
import { RadioGroup, RadioGroupItem } from "@/components/ui/radio-group";
import { toast } from "sonner";

export default function SendCampaign() {
  const { token } = useAdmin();
  const [questionnaires, setQuestionnaires] = useState<any[]>([]);
  const [loading, setLoading] = useState(true);

  const [selectedQ, setSelectedQ] = useState("");
  const [targetAudience, setTargetAudience] = useState("percentage");
  const [percentage, setPercentage] = useState([50]);
  const [specificEmails, setSpecificEmails] = useState("");
  const [subject, setSubject] = useState("We'd love your feedback, Singletrack Waitlister!");
  const [customLink, setCustomLink] = useState("");
  const [customText, setCustomText] = useState("");
  const [urlText, setUrlText] = useState("Take the Questionnaire");
  const [isSending, setIsSending] = useState(false);

  useEffect(() => {
    async function fetchQuestionnaires() {
      try {
        const apiUrl = process.env.NEXT_PUBLIC_API_URL || "http://127.0.0.1:8080";
        const res = await fetch(`${apiUrl}/admin/questionnaires`, {
          headers: { Authorization: `Bearer ${token}` }
        });
        if (res.ok) {
          const data = await res.json();
          setQuestionnaires(data.questionnaires || []);
        }
      } catch (err) {
        console.error(err);
      } finally {
        setLoading(false);
      }
    }
    if (token) fetchQuestionnaires();
  }, [token]);

  useEffect(() => {
    if (selectedQ) {
      const urlBase = typeof window !== "undefined" ? window.location.origin + "/q/" : "https://singletrackmtb.app/q/";
      setCustomLink(`${urlBase}${selectedQ}`);
    } else {
      setCustomLink("");
    }
  }, [selectedQ]);

  const handleSend = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!selectedQ) {
      toast.error("Please select a questionnaire.");
      return;
    }
    if (!subject) {
      toast.error("Subject cannot be empty.");
      return;
    }

    const confirmMsg = targetAudience === "specific" 
      ? `Are you sure you want to send this to the specified emails?`
      : targetAudience === "unanswered"
      ? `Are you sure you want to send this to all users who haven't answered it yet?`
      : targetAudience === "unreceived"
      ? `Are you sure you want to send this to all users who haven't received it yet?`
      : `Are you sure you want to send this to ${percentage[0]}% of the waitlist?`;

    if (!confirm(confirmMsg)) {
      return;
    }

    setIsSending(true);
    try {
      const urlBase = window.location.origin + "/q/";
      const apiUrl = process.env.NEXT_PUBLIC_API_URL || "http://127.0.0.1:8080";
      
      const emailList = specificEmails
        .split(",")
        .map(e => e.trim())
        .filter(e => e.length > 0);

      const res = await fetch(`${apiUrl}/admin/send-questionnaire`, {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          Authorization: `Bearer ${token}`
        },
        body: JSON.stringify({
          questionnaire_id: selectedQ,
          target_audience: targetAudience,
          percentage: targetAudience === "percentage" ? percentage[0] : undefined,
          specific_emails: targetAudience === "specific" && emailList.length > 0 ? emailList : undefined,
          subject,
          url_base: urlBase,
          url_text: urlText,
          custom_link: customLink.trim() ? customLink.trim() : undefined,
          custom_text: customText.trim() ? customText.trim() : undefined
        })
      });

      if (!res.ok) throw new Error("Failed to send campaign");

      const data = await res.json();
      toast.success(`Success! Emails sent to ${data.emails_sent} users.`);
    } catch (err: any) {
      toast.error(err.message || "An error occurred");
    } finally {
      setIsSending(false);
    }
  };

  if (loading) return <div className="text-zinc-500 animate-pulse">Loading...</div>;

  return (
    <div className="max-w-2xl mx-auto space-y-8 animate-in fade-in duration-500 pb-20">
      <div className="flex items-center gap-4">
        <Link href="/admin">
          <Button variant="ghost" size="icon" className="text-zinc-400 hover:text-white">
            <ArrowLeft size={20} />
          </Button>
        </Link>
        <div>
          <h2 className="text-3xl font-bold tracking-tight text-white mb-1">Email Campaign</h2>
          <p className="text-zinc-400">Send a questionnaire to a random sample of the waitlist.</p>
        </div>
      </div>

      <Card className="bg-zinc-900 border-zinc-800">
        <CardHeader>
          <CardTitle className="text-white">Campaign Details</CardTitle>
          <CardDescription className="text-zinc-400">A/B test by sending to a specific percentage of waitlist users.</CardDescription>
        </CardHeader>
        <CardContent>
          <form id="campaign-form" onSubmit={handleSend} className="space-y-6">
            
            <div className="space-y-3">
              <Label className="text-zinc-300">Questionnaire</Label>
              <Select value={selectedQ} onValueChange={setSelectedQ}>
                <SelectTrigger className="w-full bg-zinc-800 border-zinc-700 text-white">
                  <SelectValue placeholder="Select a questionnaire" />
                </SelectTrigger>
                <SelectContent className="bg-zinc-800 border-zinc-700 text-white">
                  {questionnaires.map(q => (
                    <SelectItem key={q.id} value={q.id}>{q.title}</SelectItem>
                  ))}
                  {questionnaires.length === 0 && (
                    <div className="p-2 text-sm text-zinc-500">No questionnaires found.</div>
                  )}
                </SelectContent>
              </Select>
            </div>

            <div className="space-y-3">
              <Label className="text-zinc-300">Email Subject</Label>
              <Input
                value={subject}
                onChange={(e) => setSubject(e.target.value)}
                className="bg-zinc-800 border-zinc-700 text-white placeholder:text-zinc-500"
              />
            </div>

            <div className="space-y-3">
              <Label className="text-zinc-300">Custom Questionnaire Link (Optional)</Label>
              <Input
                value={customLink}
                onChange={(e) => setCustomLink(e.target.value)}
                placeholder="https://singletrackmtb.app/q/123"
                className="bg-zinc-800 border-zinc-700 text-white placeholder:text-zinc-500"
              />
              <p className="text-xs text-zinc-500">
                The user ID will be appended as <code>?uid=...</code> or <code>&uid=...</code>
              </p>
            </div>

            <div className="space-y-3">
              <Label className="text-zinc-300">Custom Questionnaire Link Text (Optional)</Label>
              <Input
                value={urlText}
                onChange={(e) => setUrlText(e.target.value)}
                placeholder="Take the Questionnaire"
                className="bg-zinc-800 border-zinc-700 text-white placeholder:text-zinc-500"
              />
            </div>

            <div className="space-y-3">
              <Label className="text-zinc-300">Custom Email Body (Markdown Supported, Optional)</Label>
              <Textarea
                value={customText}
                onChange={(e) => setCustomText(e.target.value)}
                placeholder="Leave blank for default. Use {{URL}} to insert the personal link."
                className="bg-zinc-800 border-zinc-700 text-white placeholder:text-zinc-500 min-h-[150px]"
              />
              <p className="text-xs text-zinc-500">
                You can write full markdown here. Place <code>{"{{URL}}"}</code> anywhere to inject the unique link.
              </p>
            </div>

            <div className="space-y-3 pt-4 border-t border-zinc-800">
              <Label className="text-zinc-300">Target Audience</Label>
              <RadioGroup value={targetAudience} onValueChange={setTargetAudience} className="flex flex-col space-y-2 mt-2">
                <div className="flex items-center space-x-2">
                  <RadioGroupItem value="percentage" id="audience-percentage" />
                  <Label htmlFor="audience-percentage" className="text-zinc-300 flex-1 cursor-pointer">Random Sample (Percentage)</Label>
                </div>
                <div className="flex items-center space-x-2">
                  <RadioGroupItem value="specific" id="audience-specific" />
                  <Label htmlFor="audience-specific" className="text-zinc-300 flex-1 cursor-pointer">Specific Emails</Label>
                </div>
                <div className="flex items-center space-x-2">
                  <RadioGroupItem value="unanswered" id="audience-unanswered" />
                  <Label htmlFor="audience-unanswered" className="text-zinc-300 flex-1 cursor-pointer">Users who haven't answered</Label>
                </div>
                <div className="flex items-center space-x-2">
                  <RadioGroupItem value="unreceived" id="audience-unreceived" />
                  <Label htmlFor="audience-unreceived" className="text-zinc-300 flex-1 cursor-pointer">Users who haven't received it</Label>
                </div>
              </RadioGroup>
            </div>

            {targetAudience === "percentage" && (
              <div className="space-y-5 pt-4 border-t border-zinc-800">
                <div className="flex justify-between items-center">
                  <Label className="text-zinc-300">Percentage of Waitlist</Label>
                  <span className="text-orange-500 font-bold text-lg">{percentage[0]}%</span>
                </div>
                <Slider
                  value={percentage}
                  onValueChange={setPercentage}
                  max={100}
                  step={1}
                  className="py-4"
                />
                <p className="text-xs text-zinc-500">
                  A random {percentage[0]}% of all waitlist members will receive this email.
                </p>
              </div>
            )}

            {targetAudience === "specific" && (
              <div className="space-y-3 pt-4 border-t border-zinc-800">
                <Label className="text-zinc-300">Specific Emails (Comma-separated)</Label>
                <Textarea
                  value={specificEmails}
                  onChange={(e) => setSpecificEmails(e.target.value)}
                  placeholder="user1@example.com, user2@example.com"
                  className="bg-zinc-800 border-zinc-700 text-white placeholder:text-zinc-500 min-h-[100px]"
                />
              </div>
            )}

            <div className="pt-6 border-t border-zinc-800">
              <Button
                type="submit"
                disabled={isSending || questionnaires.length === 0}
                className="w-full bg-orange-600 hover:bg-orange-700 text-white h-12 text-lg font-medium transition-transform hover:scale-[1.02] gap-2"
              >
                <Send size={20} />
                {isSending ? "Sending Campaign..." : "Send Emails Now"}
              </Button>
            </div>
          </form>
        </CardContent>
      </Card>
    </div>
  );
}
