import React from "react";

export default function PrivacyPolicy() {
  return (
    <main className="min-h-screen bg-white text-neutral-900 py-20 px-4 sm:px-6 lg:px-8 font-sans">
      <div className="max-w-3xl mx-auto">
        <h1 className="text-4xl font-bold tracking-tight mb-8">Privacy Policy</h1>
        
        <p className="text-lg text-neutral-600 mb-8">
          Last updated: 06.april.2026
        </p>

        <section className="space-y-6">
          <p>
            At Singletrack ("we," "us," or "our"), we are committed to protecting your privacy. We are based in Norway, and this Privacy Policy explains how we collect, use, and share information about you when you use our mobile application ("App") and website ("Service"). We comply with the General Data Protection Regulation (GDPR) and the Norwegian Personal Data Act (Personopplysningsloven).
          </p>

          <div className="bg-neutral-100 p-4 rounded-md font-medium text-neutral-800">
            Core Principle: We do not sell, rent, or trade your personal or health data to third parties.
          </div>

          <h2 className="text-2xl font-semibold mt-8 mb-4">1. Information We Collect</h2>
          
          <h3 className="text-xl font-medium mt-4 mb-2">1.1 Information You Provide to Us</h3>
          <ul className="list-disc pl-5 space-y-2 text-neutral-700">
            <li>
              <strong>Account Information:</strong> When you create an account, we may collect your name, email address, 
              profile photo, and authentication credentials (including Apple Sign-In data).
            </li>
            <li>
              <strong>Social Data:</strong> We collect social interactions such as ride comments, trail reviews, follows, and likes.
            </li>
            <li>
              <strong>Questionnaires:</strong> Any responses provided to questionnaires or surveys within the App.
            </li>
          </ul>

          <h3 className="text-xl font-medium mt-4 mb-2">1.2 Health and Location Data</h3>
          <p className="text-neutral-700">As a ride tracking app, we rely on specific health data to provide our core services:</p>
          <ul className="list-disc pl-5 space-y-2 text-neutral-700">
            <li>
              <strong>Location Data:</strong> Precise GPS coordinates (latitude, longitude, elevation) recorded during your mountain biking activities. This data is used to map your rides, calculate statistics, and generate leaderboards.
            </li>
            <li>
              <strong>Health & Fitness Data:</strong> Metrics such as speed, hearthrate, calorie consumption, distance, ride duration, and other movement data collected during your ride.
            </li>
          </ul>

          <h3 className="text-xl font-medium mt-4 mb-2">1.3 Information We Collect Automatically</h3>
          <ul className="list-disc pl-5 space-y-2 text-neutral-700">
            <li>
              <strong>Device Information:</strong> Push tokens, device models, operating system versions, and unique device identifiers to deliver notifications and improve app performance.
            </li>
          </ul>

          <h2 className="text-2xl font-semibold mt-8 mb-4">2. How We Use Your Information</h2>
          <ul className="list-disc pl-5 space-y-2 text-neutral-700">
            <li><strong>Core Service:</strong> Recording your rides, generating heatmaps, analyzing trails, and maintaining leaderboards.</li>
            <li><strong>Social Features:</strong> Allowing you to interact with other riders and share your trail experiences. Public rides act as contributions to the community map.</li>
            <li><strong>Communication:</strong> Sending important app updates, support messages, or push notifications (if enabled).</li>
            <li><strong>App Improvement:</strong> Analyzing usage data to fix bugs, optimize performance, and detect fraudulent activities.</li>
          </ul>

          <h2 className="text-2xl font-semibold mt-8 mb-4">3. Data Storage and Processor</h2>
          <p className="text-neutral-700 mb-2">We are based in Norway. To operate our application globally and reliably we use Supabase for our database and backend services.</p>
          <ul className="list-disc pl-5 space-y-2 text-neutral-700">
            <li>
              <strong>Server Locations:</strong> Your data is processed and stored securely on servers located in London (UK) and Finland (EU). The UK is recognized by the EU as having adequate data protection laws.
            </li>
            <li>
              <strong>Data Security:</strong> We employ robust security measures provided by Supabase to protect your personal data from unauthorized access, alteration, or disclosure.
            </li>
          </ul>

          <h2 className="text-2xl font-semibold mt-8 mb-4">4. Third-Party Sharing</h2>
          <p className="text-neutral-700 mb-2">We only share information with third parties when absolutely necessary to provide our service:</p>
          <ul className="list-disc pl-5 space-y-2 text-neutral-700">
            <li>
              <strong>Service Providers:</strong> We share data with vendors, consultants, and service providers (such as Supabase for database and authentication) who carry out work on our behalf.
            </li>
            <li>
              <strong>Apple:</strong> For users signing in or registering natively with Apple Sign-In.
            </li>
            <li>
              <strong>Legal Process:</strong> We may disclose information if we believe disclosure is in accordance with, or required by, any applicable law or legal process.
            </li>
          </ul>

          <h2 className="text-2xl font-semibold mt-8 mb-4">5. Your GDPR Privacy Rights</h2>
          <p className="text-neutral-700 mb-2">Under the GDPR, you possess the following rights regarding your personal data:</p>
          <ul className="list-disc pl-5 space-y-2 text-neutral-700">
            <li><strong>Right to Access:</strong> You can request a copy of the personal data we hold about you.</li>
            <li><strong>Right to Rectification:</strong> You can request that we update or correct inaccurate data.</li>
            <li><strong>Right to Erasure (Right to be Forgotten):</strong> You can request the deletion of your account and associated ride/health data.</li>
            <li><strong>Right to Restrict Processing:</strong> You can ask us to pause processing your data.</li>
            <li><strong>Right to Data Portability:</strong> You can request your data in a structured, commonly used format.</li>
          </ul>

          <h2 className="text-2xl font-semibold mt-8 mb-4">6. Data Retention</h2>
          <p className="text-neutral-700 mb-2">
            We retain your personal data and ride history as long as your account is active. If you choose to delete your account, your personal data, including tracked rides and health data, will be permanently deleted from our servers.
          </p>

          <h2 className="text-2xl font-semibold mt-8 mb-4">7. Contact Us</h2>
          <p className="text-neutral-700">
            For privacy-related inquiries, data deletion requests, or questions regarding this policy, please contact us at:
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
