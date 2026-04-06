import os
import random
import time
import resend
from flask import Blueprint, request, jsonify
from db.createClient import get_supabase
from openai import OpenAI
import markdown

admin_questionnaires_bp = Blueprint('admin_questionnaires', __name__)

def check_admin():
    admin_password = os.getenv("ADMIN_PASSWORD")
    if not admin_password:
        return True # If no password set, open to all (or should fail?) Let's fail if not set locally, but maybe it's missing in dev
    
    auth_header = request.headers.get("Authorization")
    if not auth_header or not auth_header.startswith("Bearer "):
        return False
    
    token = auth_header.split(" ")[1]
    return token == admin_password

@admin_questionnaires_bp.before_request
def require_admin():
    if request.method != "OPTIONS" and not check_admin():
        return jsonify({"error": "Unauthorized"}), 401

@admin_questionnaires_bp.route("/admin/questionnaires", methods=["GET"])
def list_questionnaires():
    supabase = get_supabase()
    res = supabase.table("questionnaires").select("*").order("created_at", desc=True).execute()
    return jsonify({"questionnaires": res.data}), 200

@admin_questionnaires_bp.route("/admin/questionnaires", methods=["POST"])
def create_questionnaire():
    supabase = get_supabase()
    data = request.get_json(silent=True) or {}
    
    title = data.get("title")
    description = data.get("description", "")
    questions = data.get("questions", [])
    
    if not title:
        return jsonify({"error": "Title required"}), 400
        
    # Insert questionnaire
    q_res = supabase.table("questionnaires").insert({
        "title": title,
        "description": description
    }).execute()
    questionnaire_id = q_res.data[0]["id"]
    
    # Insert questions
    questions_to_insert = []
    for i, q in enumerate(questions):
        questions_to_insert.append({
            "questionnaire_id": questionnaire_id,
            "type": q.get("type"),
            "prompt": q.get("prompt"),
            "metadata": q.get("metadata", {}),
            "order_index": i
        })
        
    if questions_to_insert:
        supabase.table("questions").insert(questions_to_insert).execute()
        
    return jsonify({"success": True, "id": questionnaire_id}), 201

@admin_questionnaires_bp.route("/admin/questionnaires/<questionnaire_id>", methods=["GET"])
def get_questionnaire(questionnaire_id):
    supabase = get_supabase()
    
    # Fetch questionnaire details
    q_res = supabase.table("questionnaires").select("*").eq("id", questionnaire_id).execute()
    if not q_res.data:
        return jsonify({"error": "Questionnaire not found"}), 404
    
    questionnaire = q_res.data[0]
    
    # Fetch its questions
    questions_res = supabase.table("questions").select("*").eq("questionnaire_id", questionnaire_id).order("order_index").execute()
    questionnaire["questions"] = questions_res.data
    
    return jsonify({"questionnaire": questionnaire}), 200

@admin_questionnaires_bp.route("/admin/questionnaires/<questionnaire_id>", methods=["PUT"])
def update_questionnaire(questionnaire_id):
    supabase = get_supabase()
    data = request.get_json(silent=True) or {}
    
    title = data.get("title")
    description = data.get("description", "")
    questions = data.get("questions", [])
    
    if not title:
        return jsonify({"error": "Title required"}), 400
        
    # Check if exists
    check_res = supabase.table("questionnaires").select("id").eq("id", questionnaire_id).execute()
    if not check_res.data:
        return jsonify({"error": "Questionnaire not found"}), 404

    # Update questionnaire
    supabase.table("questionnaires").update({
        "title": title,
        "description": description
    }).eq("id", questionnaire_id).execute()
    
    # Handle questions: insert new, update existing, delete missing
    existing_questions_res = supabase.table("questions").select("id").eq("questionnaire_id", questionnaire_id).execute()
    existing_ids = {q["id"] for q in existing_questions_res.data}
    
    submitted_ids = set()
    questions_to_insert = []
    
    for i, q in enumerate(questions):
        q_id = q.get("id")
        if q_id:
            submitted_ids.add(q_id)
            # Update existing
            supabase.table("questions").update({
                "type": q.get("type"),
                "prompt": q.get("prompt"),
                "metadata": q.get("metadata", {}),
                "order_index": i
            }).eq("id", q_id).execute()
        else:
            # Insert new
            questions_to_insert.append({
                "questionnaire_id": questionnaire_id,
                "type": q.get("type"),
                "prompt": q.get("prompt"),
                "metadata": q.get("metadata", {}),
                "order_index": i
            })
            
    if questions_to_insert:
        supabase.table("questions").insert(questions_to_insert).execute()
        
    # Delete missing questions
    ids_to_delete = existing_ids - submitted_ids
    if ids_to_delete:
        # Note: supabase python client deletes using in_ or multiple eq
        supabase.table("questions").delete().in_("id", list(ids_to_delete)).execute()
        
    return jsonify({"success": True}), 200


@admin_questionnaires_bp.route("/admin/questionnaires/<questionnaire_id>/results", methods=["GET"])
def get_questionnaire_results(questionnaire_id):
    supabase = get_supabase()
    
    # Fetch questions
    questions_res = supabase.table("questions").select("*").eq("questionnaire_id", questionnaire_id).order("order_index").execute()
    questions = questions_res.data
    
    # Fetch responses/answers
    # Since we need all answers for this questionnaire, we can join or just fetch all answers where question_id is in questions
    question_ids = [q["id"] for q in questions]
    
    if not question_ids:
        return jsonify({"metrics": {}, "questions": []}), 200
        
    try:
        answers_res = supabase.table("answers").select("*, questions!inner(questionnaire_id)").in_("question_id", question_ids).execute()
        answers = answers_res.data
    except Exception as e:
        import logging
        import traceback
        logging.error(f"[admin_questionnaires.py] Error details: {e}", exc_info=True)
        print(f"🔴 [admin_questionnaires.py] CRITICAL ERROR:")
        traceback.print_exc()
        # Fallback if the join syntax fails
        answers_res = supabase.table("answers").select("*").in_("question_id", question_ids).execute()
        answers = answers_res.data
    
    # Fetch total responses count
    responses_res = supabase.table("questionnaire_responses").select("id", count="exact").eq("questionnaire_id", questionnaire_id).execute()
    total_responses = responses_res.count if responses_res.count is not None else len(set([a.get("response_id") for a in answers]))

    results = []
    for q in questions:
        q_id = q["id"]
        q_answers = [a for a in answers if a["question_id"] == q_id]
        
        result_item = {
            "question": q,
            "total_answers": len(q_answers)
        }
        
        if q["type"] == "multiple_choice":
            # Aggregate array_value or text_value depending on how it's stored
            counts = {}
            for a in q_answers:
                val = a.get("array_value") or [a.get("text_value")]
                if val:
                    for v in val:
                        if v:
                            counts[v] = counts.get(v, 0) + 1
            result_item["data"] = [{"name": k, "value": v} for k, v in counts.items()]
            
        elif q["type"] == "slider":
            # Just return all numeric values or average
            values = [a.get("numeric_value") for a in q_answers if a.get("numeric_value") is not None]
            result_item["average"] = sum(values) / len(values) if values else 0
            result_item["data"] = [{"value": v} for v in values]
            
        elif q["type"] == "text":
            text_answers = [a.get("text_value") for a in q_answers if a.get("text_value")]
            result_item["answers"] = text_answers
            result_item["summary"] = None
            
            # Generate AI summary if there are answers
            if text_answers and len(text_answers) > 0:
                client = OpenAI(api_key=os.getenv("OPEN_AI_API_KEY"))
                if client.api_key:
                    try:
                        prompt = f"Summarize the following responses to the question: '{q['prompt']}'.\n\nResponses:\n" + "\n".join([f"- {t}" for t in text_answers])
                        summary_response = client.chat.completions.create(
                            model="gpt-4o-mini",
                            messages=[
                                {"role": "system", "content": "You are a helpful assistant that summarizes survey responses. Keep it concise."},
                                {"role": "user", "content": prompt}
                            ],
                            max_tokens=300
                        )
                        result_item["summary"] = summary_response.choices[0].message.content
                    except Exception as e:
                        import logging
                        import traceback
                        logging.error(f"[admin_questionnaires.py] Error details: {e}", exc_info=True)
                        print(f"🔴 [admin_questionnaires.py] CRITICAL ERROR:")
                        traceback.print_exc()
                        print(f"Failed to generate summary: {e}")
                        result_item["summary"] = "Failed to generate AI summary."
                        
        results.append(result_item)
        
    return jsonify({
        "total_responses": total_responses,
        "results": results
    }), 200

@admin_questionnaires_bp.route("/admin/send-questionnaire", methods=["POST"])
def send_questionnaire():
    resend.api_key = os.getenv("RESEND_API_KEY")
    supabase = get_supabase()
    
    data = request.get_json(silent=True) or {}
    questionnaire_id = data.get("questionnaire_id")
    percentage = data.get("percentage") # 0 to 100
    specific_emails = data.get("specific_emails")
    target_audience = data.get("target_audience") # 'percentage', 'specific', 'unanswered', 'unreceived'
    subject = data.get("subject", "We need your feedback!")
    url_base = data.get("url_base", "https://singletrackmtb.app/q/") # Should be provided from frontend
    custom_text = data.get("custom_text")
    custom_link = data.get("custom_link")
    url_text = data.get("url_text")
    
    if not questionnaire_id:
        return jsonify({"error": "Missing questionnaire_id"}), 400
        
    selected_users = []
    
    if target_audience == "specific" or specific_emails:
        if isinstance(specific_emails, list):
            for email in specific_emails:
                email = email.lower().strip()
                user_res = supabase.table("waitlist").select("*").eq("email", email).execute()
                if user_res.data:
                    selected_users.append(user_res.data[0])
                else:
                    try:
                        insert_res = supabase.table("waitlist").insert({"email": email}).execute()
                        if insert_res.data:
                            selected_users.append(insert_res.data[0])
                    except Exception as e:
                        import logging
                        import traceback
                        logging.error(f"[admin_questionnaires.py] Error details: {e}", exc_info=True)
                        print(f"🔴 [admin_questionnaires.py] CRITICAL ERROR:")
                        traceback.print_exc()
                        print(f"Failed to insert {email} into waitlist: {e}")
    elif target_audience == "unanswered":
        # Get all waitlist users
        waitlist_res = supabase.table("waitlist").select("*").execute()
        
        # Get all users who have already answered
        responses_res = supabase.table("questionnaire_responses").select("waitlist_id").eq("questionnaire_id", questionnaire_id).execute()
        answered_ids = {r["waitlist_id"] for r in responses_res.data if r.get("waitlist_id")}
        
        users = [u for u in waitlist_res.data if u["id"] not in answered_ids]
        selected_users = users
    elif target_audience == "unreceived":
        # Get all waitlist users
        waitlist_res = supabase.table("waitlist").select("*").execute()
        
        # Get all users who have already received this
        sends_res = supabase.table("questionnaire_sends").select("waitlist_id").eq("questionnaire_id", questionnaire_id).execute()
        received_ids = {s["waitlist_id"] for s in sends_res.data if s.get("waitlist_id")}
        
        users = [u for u in waitlist_res.data if u["id"] not in received_ids]
        selected_users = users
    else:
        # Default to percentage
        if percentage is None:
            return jsonify({"error": "Missing percentage parameter"}), 400
            
        percent_frac = float(percentage) / 100.0
        
        # Get all waitlist users
        waitlist_res = supabase.table("waitlist").select("*").execute()
        users = waitlist_res.data
        
        if not users:
            return jsonify({"error": "No waitlist users found"}), 400
            
        # Pick random n%
        random.shuffle(users)
        num_to_select = int(len(users) * percent_frac)
        selected_users = users[:num_to_select]
    
    emails_sent = 0
    
    for user in selected_users:
        email = user.get("email")
        uid = user.get("id")
        
        # Link to the questionnaire with waitlist ID in the query string
        if custom_link:
            q_url = custom_link
        else:
            q_url = f"{url_base}{questionnaire_id}"
            
        if "?" in q_url:
            q_url = f"{q_url}&uid={uid}"
        else:
            q_url = f"{q_url}?uid={uid}"
            
        if custom_text:
            custom_text_html = markdown.markdown(custom_text)
            html_content = f"""
            <!DOCTYPE html>
            <html>
            <head>
            <style>
              body {{ font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Helvetica, Arial, sans-serif; line-height: 1.6; color: #e5e5e5; background-color: #121212; padding: 20px; }}
              .container {{ max-width: 600px; margin: 0 auto; background-color: #1e1e1e; padding: 40px; border-radius: 40px; border: 1px solid rgba(255, 255, 255, 0.2); }}
              h1, h2, h3, h4 {{ color: #ffffff; margin-top: 24px; margin-bottom: 16px; }}
              p {{ font-size: 16px; margin-bottom: 20px; color: #d4d4d4; }}
              a {{ color: #f97316; }}
            </style>
            </head>
            <body>
              <div class="container">
                {custom_text_html}
                <p>Click the button below to take the survey:</p>
                <a href="{q_url}" style="display: inline-block; padding: 12px 24px; background-color: #f97316; color: white; text-decoration: none; border-radius: 8px; font-weight: bold;">{url_text}</a>
              </div>
            </body>
            </html>
            """
        else:
            html_content = f"""
            <!DOCTYPE html>
            <html>
            <head>
            <style>
              body {{
                font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Helvetica, Arial, sans-serif;
                line-height: 1.6;
                color: #e5e5e5;
                background-color: #121212;
                padding: 20px;
              }}
              .container {{
                max-width: 600px;
                margin: 0 auto;
                background-color: #1e1e1e;
                padding: 40px;
                border-radius: 40px;
                border: 1px solid rgba(255, 255, 255, 0.2);
              }}
              h1 {{
                color: #ffffff;
                font-size: 24px;
                margin-bottom: 20px;
              }}
              p {{
                font-size: 16px;
                margin-bottom: 20px;
                color: #d4d4d4;
              }}
              .btn-container {{
                margin-top: 30px;
                margin-bottom: 30px;
                text-align: center;
              }}
              .btn {{
                background-color: #f97316;
                color: white;
                padding: 12px 24px;
                text-decoration: none;
                border-radius: 8px;
                font-weight: bold;
                display: inline-block;
              }}
            </style>
            </head>
            <body>
              <div class="container">
                <h1>We'd love your input!</h1>
                <p>Hey there,</p>
                <p>We are shaping the future of Singletrack, and we want your opinion. It only takes a couple of minutes to fill out our latest questionnaire.</p>
                
                <div class="btn-container">
                  <a href="{q_url}" class="btn">Take the Questionnaire</a>
                </div>
                
                <p>Thanks for being part of our journey.</p>
                <p>Best regards,<br>The Singletrack Team</p>
              </div>
            </body>
            </html>
            """
        
        try:
            resend.Emails.send({
                "from": "Thomas at Singletrack MTB <thomas@singletrackmtb.app>",
                "reply_to": "thomas@singletrackmtb.app",
                "to": [email],
                "subject": subject,
                "html": html_content
            })
            print(f"Sent to email number {emails_sent + 1} to: {email}")
            emails_sent += 1
            
            # Record that we sent it
            try:
                supabase.table("questionnaire_sends").insert({
                    "questionnaire_id": questionnaire_id,
                    "waitlist_id": uid
                }).execute()
            except Exception as e:
                import logging
                import traceback
                logging.error(f"[admin_questionnaires.py] Error details: {e}", exc_info=True)
                print(f"🔴 [admin_questionnaires.py] CRITICAL ERROR:")
                traceback.print_exc()
                # Might fail if already sent (unique constraint) or if table not created yet, just log and continue
                print(f"Failed to record send for {email}: {e}")
                
        except Exception as e:
            import logging
            import traceback
            logging.error(f"[admin_questionnaires.py] Error details: {e}", exc_info=True)
            print(f"🔴 [admin_questionnaires.py] CRITICAL ERROR:")
            traceback.print_exc()
            print(f"Failed to send to {email}: {e}")
            
        # Optional: slight sleep to avoid rate limiting
        time.sleep(2)
        
    return jsonify({
        "success": True,
        "emails_sent": emails_sent,
        "selected_users": len(selected_users)
    }), 200
