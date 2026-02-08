import React from "react";

export default function PrivacyPolicy() {
  return (
    <main className="min-h-screen bg-white text-neutral-900 py-20 px-4 sm:px-6 lg:px-8 font-sans">
      <div className="max-w-3xl mx-auto">
        <h1 className="text-4xl font-bold tracking-tight mb-8">Privacy Policy</h1>
        
        <p className="text-lg text-neutral-600 mb-8">
          Last updated: {new Date().toLocaleDateString()}
        </p>

        <section className="space-y-6">
          <p>
            At Singletrack ("we," "us," or "our"), we are committed to protecting your privacy. 
            This Privacy Policy explains how we collect, use, and share information about you when you 
            use our mobile application ("App") and website ("Service").
          </p>

          <h2 className="text-2xl font-semibold mt-8 mb-4">1. Information We Collect</h2>
          
          <h3 className="text-xl font-medium mt-4 mb-2">1.1 Information You Provide to Us</h3>
          <ul className="list-disc pl-5 space-y-2 text-neutral-700">
            <li>
              <strong>Account Information:</strong> When you create an account, we may collect your name, email address, 
              password, and profile photo.
            </li>
            <li>
              <strong>Waitlist Information:</strong> If you sign up for our waitlist, we collect your email address 
              to notify you about our launch and updates.
            </li>
            <li>
              <strong>User Content:</strong> We collect content you create, such as ride titles, descriptions, 
              photos, comments on rides, and other interactions within the community features.
            </li>
            <li>
              <strong>Communications:</strong> If you contact us directly, we may receive additional information 
              about you, such as the contents of your messages and any attachments you may send us.
            </li>
          </ul>

          <h3 className="text-xl font-medium mt-4 mb-2">1.2 Information We Collect Automatically</h3>
          <ul className="list-disc pl-5 space-y-2 text-neutral-700">
            <li>
              <strong>Location and Sensor Data:</strong> The core functionality of Singletrack requires collecting 
              precise location data (GPS) and sensor data (accelerometer, gyroscope, barometer) from your device 
              while you are recording a ride. This data is used to map your rides, calculate statistics (speed, 
              elevation, airtime), and generate leaderboards. We collect this data only when you initiate a 
              ride recording.
            </li>
            <li>
              <strong>Device Information:</strong> We may collect information about the device you use to access 
              the App, including the hardware model, operating system and version, and unique device identifiers.
            </li>
            <li>
              <strong>Usage Information:</strong> We collect information about your interactions with our Service, 
              such as the features you use and the time you spend on the App.
            </li>
          </ul>

          <h2 className="text-2xl font-semibold mt-8 mb-4">2. How We Use Your Information</h2>
          <p>We use the information we collect to:</p>
          <ul className="list-disc pl-5 space-y-2 text-neutral-700">
            <li>Provide, maintain, and improve our Service;</li>
            <li>Process and complete transactions, and send you related information;</li>
            <li>Send you technical notices, updates, security alerts, and support and administrative messages;</li>
            <li>Respond to your comments, questions, and requests and provide customer service;</li>
            <li>Communicate with you about products, services, offers, promotions, rewards, and events offered by Singletrack;</li>
            <li>Monitor and analyze trends, usage, and activities in connection with our Service;</li>
            <li>Personalize and improve the Service and provide content or features that match user profiles or interests;</li>
            <li>Facilitate contests, sweepstakes, and promotions and process and deliver entries and rewards; and</li>
            <li>Detect, investigate, and prevent fraudulent transactions and other illegal activities and protect the rights and property of Singletrack and others.</li>
          </ul>

          <h2 className="text-2xl font-semibold mt-8 mb-4">3. Sharing of Information</h2>
          <p>We may share information about you as follows or as otherwise described in this Privacy Policy:</p>
          <ul className="list-disc pl-5 space-y-2 text-neutral-700">
            <li>
              <strong>With other users:</strong> Information about your rides (route, stats, photos) and your profile 
              information will be visible to other users of the Service according to your privacy settings. 
              Public rides act as contributions to the community map and leaderboards.
            </li>
            <li>
              <strong>With vendors, consultants, and other service providers:</strong> We use third-party services 
              such as Supabase (for database and authentication) who need access to such information to carry 
              out work on our behalf.
            </li>
            <li>
              <strong>In response to legal process:</strong> We may disclose information if we believe disclosure 
              is in accordance with, or required by, any applicable law or legal process.
            </li>
            <li>
              <strong>With your consent:</strong> We may share information about you with your consent or at your direction.
            </li>
          </ul>

           <h2 className="text-2xl font-semibold mt-8 mb-4">4. Data Retention</h2>
           <p>
             We store the information we collect about you for as long as is necessary for the purpose(s) for which 
             we originally collected it. We may retain certain information for legitimate business purposes or as 
             required by law.
           </p>

          <h2 className="text-2xl font-semibold mt-8 mb-4">5. Your Choices</h2>
          <h3 className="text-xl font-medium mt-4 mb-2">Account Information</h3>
          <p>
            You may update, correct, or delete information about you at any time by logging into your online 
            account or by emailing us at <a href="mailto:thomas.myrsethb@outlook.com" className="text-blue-600 hover:underline">thomas.myrsethb@outlook.com</a>. 
            If you wish to delete or deactivate your account, please email us, but note that we may retain certain 
            information as required by law or for legitimate business purposes.
          </p>
          
          <h3 className="text-xl font-medium mt-4 mb-2">Location Information</h3>
          <p>
            You can stop the collection of location information at any time by denying the App access to location 
            services in your device settings. However, note that this will disable the core ride tracking 
            functionality of the App.
          </p>

          <h2 className="text-2xl font-semibold mt-8 mb-4">6. Contact Us</h2>
          <p>
            If you have any questions about this Privacy Policy, please contact us at: 
            <a href="mailto:thomas.myrsethb@outlook.com" className="text-blue-600 hover:underline ml-1">thomas.myrsethb@outlook.com</a>.
          </p>
        </section>
      </div>
    </main>
  );
}
