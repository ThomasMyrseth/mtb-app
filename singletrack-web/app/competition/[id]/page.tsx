"use client";

import { useEffect, useState } from "react";
import { useParams } from "next/navigation";

const APP_STORE_URL = "https://apps.apple.com/app/singletrack-mtb/id6738063804";
const FLASK_BASE = process.env.NEXT_PUBLIC_API_URL ?? "https://mtb-rider-server-165012395286.europe-north1.run.app";

interface Competition {
  id: string;
  name: string;
  description?: string;
  starts_at: string;
  ends_at: string;
}

export default function CompetitionRedirectPage() {
  const { id } = useParams<{ id: string }>();
  const [competition, setCompetition] = useState<Competition | null>(null);
  const [showAppStore, setShowAppStore] = useState(false);

  useEffect(() => {
    // Fetch competition metadata for the page content
    fetch(`${FLASK_BASE}/competitions/${id}`)
      .then((r) => r.json())
      .then(setCompetition)
      .catch(() => {});

    // Try to open the app via deep link
    const deepLink = `mtb://competition/${id}`;
    window.location.href = deepLink;

    // If still here after 1.5s, app is not installed
    const timer = setTimeout(() => setShowAppStore(true), 1500);
    return () => clearTimeout(timer);
  }, [id]);

  const formattedDate = (iso: string) =>
    new Date(iso).toLocaleDateString(undefined, { month: "short", day: "numeric", year: "numeric" });

  return (
    <main className="min-h-screen bg-white flex flex-col items-center justify-center px-6 py-12">
      <div className="max-w-sm w-full text-center space-y-6">
        {/* Logo / brand */}
        <p className="text-xs font-bold tracking-widest text-orange-500 uppercase">
          Singletrack MTB
        </p>

        {/* Competition info */}
        {competition ? (
          <div className="space-y-2">
            <p className="text-xs text-gray-400 uppercase tracking-widest">Segment Challenge</p>
            <h1 className="text-3xl font-black text-black">{competition.name}</h1>
            {competition.description && (
              <p className="text-gray-500 text-sm">{competition.description}</p>
            )}
            <p className="text-gray-400 text-sm">
              {formattedDate(competition.starts_at)} – {formattedDate(competition.ends_at)}
            </p>
          </div>
        ) : (
          <div className="space-y-2">
            <h1 className="text-2xl font-black text-black">MTB Competition</h1>
            <p className="text-gray-400 text-sm">Loading event details…</p>
          </div>
        )}

        {/* CTA */}
        {showAppStore ? (
          <div className="space-y-4 pt-4">
            <p className="text-gray-600 text-sm">
              Open in the Singletrack MTB app to compete and see the live leaderboard.
            </p>
            <a
              href={APP_STORE_URL}
              className="block bg-black text-white font-semibold py-3 px-6 rounded-full hover:bg-gray-800 transition"
            >
              Download Singletrack MTB
            </a>
            <p className="text-gray-400 text-xs">Available on iPhone</p>
          </div>
        ) : (
          <p className="text-gray-400 text-sm pt-4">Opening app…</p>
        )}
      </div>
    </main>
  );
}
