import os
import time
import resend
from flask import Blueprint, request, jsonify
from db.createClient import get_supabase

waitlist_bp = Blueprint('waitlist', __name__)

@waitlist_bp.route("/waitlist/send-welcome-emails", methods=["POST"])
def send_welcome_emails():
    resend.api_key = os.getenv("RESEND_API_KEY")
    supabase = get_supabase()
    
    data = request.get_json(silent=True) or {}
    test_email = data.get("test_email")

    if test_email:
        # Send only to the test email
        response = supabase.table("waitlist").select("*").eq("email", test_email).execute()
        users = response.data
        if not users:
            # If not in the waitlist table, we can still send a test, but we won't have an ID to update
            users = [{"email": test_email, "id": None}]
    else:
        # Fetch everyone who hasn't received the welcome email yet
        # Uses is_ to check for false or null
        response = supabase.table("waitlist").select("*").eq("has_received_welcome_email", False).execute()
        users = response.data
        
        # Also let's catch users where has_received_welcome_email is null (before the column had a default)
        null_response = supabase.table("waitlist").select("*").is_("has_received_welcome_email", 'null').execute()
        if null_response.data:
            users.extend(null_response.data)

    emails_sent = []
    failed_emails = []

    html_content = """
    <!DOCTYPE html>
    <html>
    <head>
    <style>
      body {
        font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Helvetica, Arial, sans-serif;
        line-height: 1.6;
        color: #e5e5e5;
        background-color: #121212;
        padding: 20px;
      }
      .container {
        max-width: 600px;
        margin: 0 auto;
        background-color: #1e1e1e;
        padding: 40px;
        border-radius: 40px;
        border: 1px solid rgba(255, 255, 255, 0.2);
        box-shadow: 0 25px 50px -12px rgba(0, 0, 0, 0.5);
      }
      .header {
        text-align: center;
        margin-bottom: 30px;
      }
      h1 {
        color: #ffffff;
        font-size: 28px;
        margin-bottom: 10px;
        font-weight: 700;
        letter-spacing: -0.025em;
      }
      p {
        font-size: 16px;
        margin-bottom: 20px;
        color: #d4d4d4;
      }
      .highlight {
        color: #f97316;
        font-weight: 600;
      }
      .footer {
        margin-top: 40px;
        font-size: 14px;
        color: #a3a3a3;
        text-align: center;
      }
    </style>
    </head>
    <body>
      <div class="container">
        <div class="header">
          <h1>Welcome to Singletrack! 🚵‍♂️</h1>
        </div>
        <p>Hey there,</p>
        <p>Thanks for joining the Singletrack waitlist! You're among the first in line to experience our new app.</p>
        <p>We are currently working on the final beta and will <span class="highlight">soon open for test users</span>. You will get a link to download the beta <span class="highlight">within a couple of weeks</span>.</p>
        <p>We can't wait to share what we've been building with you. Stay tuned!</p>
        <div class="footer">
          Best regards,<br>The Singletrack Team
        </div>
      </div>
    </body>
    </html>
    """

    for user in users:
        email = user.get("email")
        try:
            r = resend.Emails.send({
                "from": "Thomas at Singletrack MTB <thomas@singletrackmtb.app>", # Update this to your verified sender domain if different
                "reply_to": "thomas@singletrackmtb.app",
                "to": [email],
                "subject": "Welcome to Singletrack! 🚵‍♂️",
                "html": html_content
            })
            
            # On success, update the DB if the user has an ID
            user_id = user.get("id")
            if user_id:
                supabase.table("waitlist").update({"has_received_welcome_email": True}).eq("id", user_id).execute()
            
            emails_sent.append(email)
        except Exception as e:
            import logging
            import traceback
            logging.error(f"[waitlist.py] Error details: {e}", exc_info=True)
            print(f"🔴 [waitlist.py] CRITICAL ERROR:")
            traceback.print_exc()
            print(f"Failed to send to {email}: {e}")
            failed_emails.append({"email": email, "error": str(e)})
        
        # Sleep to avoid rate limiting
        time.sleep(2)

    return jsonify({
        "emails_sent": emails_sent,
        "num_sent": len(emails_sent),
        "failed_emails": failed_emails,
        "num_failed": len(failed_emails)
    }), 200
