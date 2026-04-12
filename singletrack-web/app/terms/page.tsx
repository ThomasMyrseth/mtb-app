import React from "react";

export default function TermsAndConditions() {
  return (
    <main className="min-h-screen bg-white text-neutral-900 py-20 px-4 sm:px-6 lg:px-8 font-sans">
      <div className="max-w-3xl mx-auto">
        <h1 className="text-4xl font-bold tracking-tight mb-8">Terms and Conditions</h1>
        
        <p className="text-lg text-neutral-600 mb-8">
          Last updated: 06.april.2026
        </p>

        <section className="space-y-6">
          <p>
            Welcome to Singletrack! These Terms and Conditions outline the rules and regulations for the use of our mountain biking social and tracking application (the "App") and website ("Service").
          </p>

          <p>
            By accessing or using the App, you agree to comply with and be bound by these Terms. If you disagree with any part of the terms, you may not access the service.
          </p>

          <h2 className="text-2xl font-semibold mt-8 mb-4">1. Description of Service</h2>
          <p className="text-neutral-700">
            Singletrack is a free mobile community platform for mountain biking enthusiasts. We provide a platform for mountain bikers to track their rides, discover trails, participate in leaderboards, and connect with other riders.
          </p>

          <h2 className="text-2xl font-semibold mt-8 mb-4">2. User Accounts</h2>
          <ul className="list-disc pl-5 space-y-2 text-neutral-700">
            <li>
              <strong>Age Requirement:</strong> You must be at least 13 years old to use the App. Users under the age of 18 must have parental consent.
            </li>
            <li>
              <strong>Account Security:</strong> You are responsible for safeguarding the password or credentials you use to access the App and for any activities or actions under your password.
            </li>
          </ul>

          <h2 className="text-2xl font-semibold mt-8 mb-4">3. Assumption of Risk</h2>
          <div className="bg-red-50 text-red-900 p-4 rounded-md font-medium border border-red-200">
            Mountain biking is an inherently dangerous sport. You use Singletrack entirely at your own risk.
          </div>
          <ul className="list-disc pl-5 space-y-2 mt-4 text-neutral-700">
            <li>
              <strong>Use at Your Own Risk:</strong> The App provides trail information and ride tracking, but conditions change frequently due to weather, maintenance, and other factors. We do not guarantee the safety, accuracy, or ridability of any trail.
            </li>
            <li>
              <strong>Limitations of Liability:</strong> Enkel Læring AS (org.nr. 935 422 728) shall not be held liable for any personal injury, property damage, or death resulting from your use of the App or reliance on its data. You agree that you alone are responsible for your safety on the trail.
            </li>
          </ul>

          <h2 className="text-2xl font-semibold mt-8 mb-4">4. User-Generated Content (UGC)</h2>
          <p className="text-neutral-700 mb-2">Singletrack allows you to record rides, post comments, review trails, and share other content ("Content").</p>
          <ul className="list-disc pl-5 space-y-2 text-neutral-700">
            <li>
              <strong>Ownership:</strong> You retain all rights to the Content you post. By posting Content, you grant us a non-exclusive, royalty-free, worldwide license to use, publicly display, run, and distribute your Content on our App to operate the service.
            </li>
            <li>
              <strong>Acceptable Use:</strong> You agree not to post Content that is unlawful, defamatory, abusive, or promotes illegal activities.
            </li>
            <li>
              <strong>Moderation:</strong> We have the right, but not the obligation, to monitor and review all Content and reserve the right to remove any Content that violates these Terms or is otherwise objectionable.
            </li>
          </ul>

          <h2 className="text-2xl font-semibold mt-8 mb-4">5. Intellectual Property</h2>
          <p className="text-neutral-700">
            The App and its original content (excluding User-Generated Content), features, and functionality are and will remain the exclusive property of Enkel Læring AS (org.nr. 935 422 728) and its licensors.
          </p>

          <h2 className="text-2xl font-semibold mt-8 mb-4">6. Prohibited Activities</h2>
          <p className="text-neutral-700 mb-2">You agree not to engage in any of the following restricted activities:</p>
          <ul className="list-disc pl-5 space-y-2 text-neutral-700">
            <li>Trespassing on private property while using the App.</li>
            <li>Falsifying ride data or cheating on leaderboards.</li>
            <li>Reverse engineering or attempting to extract the underlying source code of the App.</li>
          </ul>

          <h2 className="text-2xl font-semibold mt-8 mb-4">7. Termination</h2>
          <p className="text-neutral-700">
            We may terminate or suspend your account and bar access to the Service immediately, without prior notice or liability, under our sole discretion, for any reason whatsoever and without limitation, including but not limited to a breach of the Terms.
          </p>

          <h2 className="text-2xl font-semibold mt-8 mb-4">8. Governing Law</h2>
          <p className="text-neutral-700">
            These Terms shall be governed and construed in accordance with the laws of Norway, without regard to its conflict of law provisions. Any disputes will be subject to the exclusive jurisdiction of the courts of Norway.
          </p>

          <h2 className="text-2xl font-semibold mt-8 mb-4">9. Changes to Terms</h2>
          <p className="text-neutral-700">
            We reserve the right, at our sole discretion, to modify or replace these Terms at any time. We will try to provide at least 30 days' notice prior to any new terms taking effect.
          </p>

          <h2 className="text-2xl font-semibold mt-8 mb-4">10. Contact Us</h2>
          <p className="text-neutral-700">
            If you have any questions about these Terms, please contact us at:
          </p>
          <ul className="list-none pl-0 mt-2 space-y-1 text-neutral-700">
            <li><strong>Company:</strong> Enkel Læring AS</li>
            <li><strong>Organisation Number:</strong> 935 422 728</li>
            <li><strong>Email:</strong> <a href="mailto:thomas@singletrackmtb.app" className="text-blue-600 hover:underline">thomas@singletrackmtb.app</a></li>
          </ul>
        </section>
      </div>
    </main>
  );
}
