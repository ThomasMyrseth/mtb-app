import os
import random
import time
import uuid
import resend
import logging
import markdown
from flask import Blueprint, request, jsonify
from openai import OpenAI
from sqlalchemy import delete, func, select, update
from db.database import Database
from db.admin.database import (
    Answer, Questionnaire, Question, QuestionnaireResponse,
    QuestionnaireSend, Waitlist,
)

_db = Database()

admin_questionnaires_bp = Blueprint('admin_questionnaires', __name__)


def check_admin():
    admin_password = os.getenv("ADMIN_PASSWORD")
    if not admin_password:
        logging.error("[admin_questionnaires] ADMIN_PASSWORD is not set")
        return False
    auth_header = request.headers.get("Authorization")
    if not auth_header or not auth_header.startswith("Bearer "):
        logging.error("[admin_questionnaires] Invalid or missing authorization header")
        return False
    token = auth_header.split(" ")[1]
    return token == admin_password


@admin_questionnaires_bp.before_request
def require_admin():
    if request.method != "OPTIONS" and not check_admin():
        logging.error("[admin_questionnaires] Unauthorized access attempt")
        return jsonify({"error": "Unauthorized"}), 401


def _questionnaire_to_dict(q: Questionnaire) -> dict:
    return {
        "id": str(q.id),
        "title": q.title,
        "description": q.description,
        "active": q.active,
        "created_at": q.created_at.isoformat() if q.created_at else None,
    }


def _question_to_dict(q: Question) -> dict:
    return {
        "id": str(q.id),
        "questionnaire_id": str(q.questionnaire_id),
        "type": q.type,
        "prompt": q.prompt,
        "metadata": q.question_metadata or {},
        "order_index": q.order_index,
        "created_at": q.created_at.isoformat() if q.created_at else None,
    }


@admin_questionnaires_bp.route("/admin/questionnaires", methods=["GET"])
def list_questionnaires():
    with _db.Session() as session:
        try:
            rows = session.scalars(
                select(Questionnaire).order_by(Questionnaire.created_at.desc())
            ).all()
            return jsonify({"questionnaires": [_questionnaire_to_dict(r) for r in rows]}), 200
        except Exception as e:
            logging.error(f"[admin_questionnaires] Error: {e}", exc_info=True)
            return jsonify({"error": "Internal server error"}), 500


@admin_questionnaires_bp.route("/admin/questionnaires", methods=["POST"])
def create_questionnaire():
    data = request.get_json(silent=True) or {}
    title = data.get("title")
    description = data.get("description", "")
    questions = data.get("questions", [])
    if not title:
        return jsonify({"error": "Title required"}), 400

    with _db.Session() as session:
        try:
            questionnaire = Questionnaire(title=title, description=description)
            session.add(questionnaire)
            session.flush()

            for i, q in enumerate(questions):
                session.add(Question(
                    questionnaire_id=questionnaire.id,
                    type=q.get("type"),
                    prompt=q.get("prompt"),
                    question_metadata=q.get("metadata", {}),
                    order_index=i,
                ))

            session.commit()
            return jsonify({"success": True, "id": str(questionnaire.id)}), 201
        except Exception as e:
            session.rollback()
            logging.error(f"[admin_questionnaires] Error: {e}", exc_info=True)
            return jsonify({"error": "Internal server error"}), 500


@admin_questionnaires_bp.route("/admin/questionnaires/<questionnaire_id>", methods=["GET"])
def get_questionnaire(questionnaire_id):
    with _db.Session() as session:
        try:
            qid = uuid.UUID(questionnaire_id)
            questionnaire = session.scalar(select(Questionnaire).where(Questionnaire.id == qid))
            if not questionnaire:
                return jsonify({"error": "Questionnaire not found"}), 404

            questions = session.scalars(
                select(Question)
                .where(Question.questionnaire_id == qid)
                .order_by(Question.order_index)
            ).all()

            result = _questionnaire_to_dict(questionnaire)
            result["questions"] = [_question_to_dict(q) for q in questions]
            return jsonify({"questionnaire": result}), 200
        except Exception as e:
            logging.error(f"[admin_questionnaires] Error: {e}", exc_info=True)
            return jsonify({"error": "Internal server error"}), 500


@admin_questionnaires_bp.route("/admin/questionnaires/<questionnaire_id>", methods=["PUT"])
def update_questionnaire(questionnaire_id):
    data = request.get_json(silent=True) or {}
    title = data.get("title")
    description = data.get("description", "")
    questions_data = data.get("questions", [])
    if not title:
        return jsonify({"error": "Title required"}), 400

    with _db.Session() as session:
        try:
            qid = uuid.UUID(questionnaire_id)

            session.execute(
                update(Questionnaire)
                .where(Questionnaire.id == qid)
                .values(title=title, description=description)
            )

            existing_ids = set(session.scalars(
                select(Question.id).where(Question.questionnaire_id == qid)
            ).all())

            submitted_ids = set()
            for i, q in enumerate(questions_data):
                q_id = q.get("id")
                if q_id:
                    q_uuid = uuid.UUID(q_id)
                    submitted_ids.add(q_uuid)
                    session.execute(
                        update(Question)
                        .where(Question.id == q_uuid)
                        .values(
                            type=q.get("type"),
                            prompt=q.get("prompt"),
                            question_metadata=q.get("metadata", {}),
                            order_index=i,
                        )
                    )
                else:
                    session.add(Question(
                        questionnaire_id=qid,
                        type=q.get("type"),
                        prompt=q.get("prompt"),
                        question_metadata=q.get("metadata", {}),
                        order_index=i,
                    ))

            ids_to_delete = existing_ids - submitted_ids
            if ids_to_delete:
                session.execute(delete(Question).where(Question.id.in_(ids_to_delete)))

            session.commit()
            return jsonify({"success": True}), 200
        except Exception as e:
            session.rollback()
            logging.error(f"[admin_questionnaires] Error: {e}", exc_info=True)
            return jsonify({"error": "Internal server error"}), 500


@admin_questionnaires_bp.route("/admin/questionnaires/<questionnaire_id>/results", methods=["GET"])
def get_questionnaire_results(questionnaire_id):
    with _db.Session() as session:
        try:
            qid = uuid.UUID(questionnaire_id)

            questions = session.scalars(
                select(Question)
                .where(Question.questionnaire_id == qid)
                .order_by(Question.order_index)
            ).all()

            question_ids = [q.id for q in questions]
            if not question_ids:
                return jsonify({"metrics": {}, "questions": []}), 200

            answers = session.scalars(
                select(Answer).where(Answer.question_id.in_(question_ids))
            ).all()

            total_responses = session.scalar(
                select(func.count()).select_from(QuestionnaireResponse)
                .where(QuestionnaireResponse.questionnaire_id == qid)
            ) or 0

            # Collect into plain structures before the session closes
            q_data = [(q.id, _question_to_dict(q)) for q in questions]
            answers_by_question: dict[uuid.UUID, list[dict]] = {}
            for a in answers:
                answers_by_question.setdefault(a.question_id, []).append({
                    "text_value": a.text_value,
                    "numeric_value": float(a.numeric_value) if a.numeric_value is not None else None,
                    "array_value": a.array_value,
                })
        except Exception as e:
            logging.error(f"[admin_questionnaires] Error: {e}", exc_info=True)
            return jsonify({"error": "Internal server error"}), 500

    client = OpenAI(api_key=os.getenv("OPEN_AI_API_KEY"))
    results = []

    for q_id, q_dict in q_data:
        q_answers = answers_by_question.get(q_id, [])
        result_item = {"question": q_dict, "total_answers": len(q_answers)}

        if q_dict["type"] == "multiple_choice":
            counts: dict[str, int] = {}
            for a in q_answers:
                vals = a["array_value"] if isinstance(a["array_value"], list) else []
                if not vals and a["text_value"]:
                    vals = [a["text_value"]]
                for v in vals:
                    if v:
                        counts[v] = counts.get(v, 0) + 1
            result_item["data"] = [{"name": k, "value": v} for k, v in counts.items()]

        elif q_dict["type"] == "slider":
            values = [a["numeric_value"] for a in q_answers if a["numeric_value"] is not None]
            result_item["average"] = sum(values) / len(values) if values else 0
            result_item["data"] = [{"value": v} for v in values]

        elif q_dict["type"] == "text":
            text_answers = [a["text_value"] for a in q_answers if a["text_value"]]
            result_item["answers"] = text_answers
            result_item["summary"] = None

            if text_answers and client.api_key:
                try:
                    prompt = (
                        f"Summarize the following responses to the question: '{q_dict['prompt']}'.\n\n"
                        f"Responses:\n" + "\n".join(f"- {t}" for t in text_answers)
                    )
                    summary_response = client.chat.completions.create(
                        model="gpt-4o-mini",
                        messages=[
                            {"role": "system", "content": "You are a helpful assistant that summarizes survey responses. Keep it concise."},
                            {"role": "user", "content": prompt},
                        ],
                        max_tokens=300,
                    )
                    result_item["summary"] = summary_response.choices[0].message.content
                except Exception as e:
                    logging.error(f"[admin_questionnaires] OpenAI error: {e}", exc_info=True)
                    result_item["summary"] = "Failed to generate AI summary."

        results.append(result_item)

    return jsonify({"total_responses": total_responses, "results": results}), 200


@admin_questionnaires_bp.route("/admin/send-questionnaire", methods=["POST"])
def send_questionnaire():
    resend.api_key = os.getenv("RESEND_API_KEY")

    data = request.get_json(silent=True) or {}
    questionnaire_id = data.get("questionnaire_id")
    percentage = data.get("percentage")
    specific_emails = data.get("specific_emails")
    target_audience = data.get("target_audience")
    subject = data.get("subject", "We need your feedback!")
    url_base = data.get("url_base", "https://singletrackmtb.app/q/")
    custom_text = data.get("custom_text")
    custom_link = data.get("custom_link")
    url_text = data.get("url_text") or "Take the Questionnaire"

    if not questionnaire_id:
        return jsonify({"error": "Missing questionnaire_id"}), 400

    qid = uuid.UUID(questionnaire_id)
    selected_users: list[tuple[str, uuid.UUID]] = []  # (email, id)

    with _db.Session() as session:
        try:
            if target_audience == "specific" or specific_emails:
                if isinstance(specific_emails, list):
                    for email_addr in specific_emails:
                        email_addr = email_addr.lower().strip()
                        user = session.scalar(select(Waitlist).where(Waitlist.email == email_addr))
                        if not user:
                            user = Waitlist(email=email_addr)
                            session.add(user)
                            session.flush()
                        selected_users.append((user.email, user.id))
                    session.commit()

            elif target_audience == "unanswered":
                answered_ids = set(session.scalars(
                    select(QuestionnaireResponse.waitlist_id)
                    .where(QuestionnaireResponse.questionnaire_id == qid)
                    .where(QuestionnaireResponse.waitlist_id.isnot(None))
                ).all())
                users = session.scalars(select(Waitlist)).all()
                selected_users = [(u.email, u.id) for u in users if u.id not in answered_ids]

            elif target_audience == "unreceived":
                received_ids = set(session.scalars(
                    select(QuestionnaireSend.waitlist_id)
                    .where(QuestionnaireSend.questionnaire_id == qid)
                    .where(QuestionnaireSend.waitlist_id.isnot(None))
                ).all())
                users = session.scalars(select(Waitlist)).all()
                selected_users = [(u.email, u.id) for u in users if u.id not in received_ids]

            else:
                if percentage is None:
                    return jsonify({"error": "Missing percentage parameter"}), 400
                users = list(session.scalars(select(Waitlist)).all())
                if not users:
                    return jsonify({"error": "No waitlist users found"}), 400
                random.shuffle(users)
                num = int(len(users) * float(percentage) / 100.0)
                selected_users = [(u.email, u.id) for u in users[:num]]

        except Exception as e:
            session.rollback()
            logging.error(f"[admin_questionnaires] Error: {e}", exc_info=True)
            return jsonify({"error": "Internal server error"}), 500

    emails_sent = 0

    for email, uid in selected_users:
        q_url = custom_link or f"{url_base}{questionnaire_id}"
        separator = "&" if "?" in q_url else "?"
        q_url = f"{q_url}{separator}uid={uid}"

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
                "html": html_content,
            })
            logging.info(f"[admin_questionnaires] Sent email {emails_sent + 1} to: {email}")
            emails_sent += 1

            with _db.Session() as session:
                try:
                    session.add(QuestionnaireSend(questionnaire_id=qid, waitlist_id=uid))
                    session.commit()
                except Exception as e:
                    session.rollback()
                    logging.error(f"[admin_questionnaires] Failed to record send for {email}: {e}", exc_info=True)

        except Exception as e:
            logging.error(f"[admin_questionnaires] Failed to send to {email}: {e}", exc_info=True)

        time.sleep(2)

    return jsonify({
        "success": True,
        "emails_sent": emails_sent,
        "selected_users": len(selected_users),
    }), 200
