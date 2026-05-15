import uuid
import logging
import traceback
from flask import Blueprint, request, jsonify
from sqlalchemy import select
from db.database import db
from db.admin.database import Questionnaire, Question, QuestionnaireResponse, Answer
from db.admin.schema import QuestionnaireWithQuestions, QuestionSchema

questionnaires_bp = Blueprint('questionnaires', __name__)

@questionnaires_bp.route("/questionnaires/<questionnaire_id>", methods=["GET"])
def get_questionnaire(questionnaire_id):
    try:
        qid = uuid.UUID(questionnaire_id)
        questionnaire = db.session.scalar(
            select(Questionnaire).where(Questionnaire.id == qid, Questionnaire.active == True)
        )
        if not questionnaire:
            return jsonify({"error": "Questionnaire not found or inactive"}), 404

        questions = db.session.scalars(
            select(Question)
            .where(Question.questionnaire_id == qid)
            .order_by(Question.order_index)
        ).all()

        result = QuestionnaireWithQuestions.model_validate(questionnaire)
        result.questions = [QuestionSchema.model_validate(q) for q in questions]

        return jsonify({
            "questionnaire": result.model_dump(mode="json", exclude={"questions"}),
            "questions": [q.model_dump(mode="json") for q in result.questions],
        }), 200
    except Exception as e:
        logging.error(f"[questionnaires.py] Error details: {e}", exc_info=True)
        print(f"🔴 [questionnaires.py] CRITICAL ERROR:")
        traceback.print_exc()
        return jsonify({"error": str(e)}), 500


@questionnaires_bp.route("/questionnaires/<questionnaire_id>/responses", methods=["POST"])
def submit_response(questionnaire_id):
    data = request.get_json(silent=True) or {}

    waitlist_id = data.get("waitlist_id")
    answers = data.get("answers")  # dict of question_id -> { text_value, numeric_value, array_value }

    if not waitlist_id or not answers:
        return jsonify({"error": "Missing waitlist_id or answers"}), 400

    try:
        qid = uuid.UUID(questionnaire_id)
        response = QuestionnaireResponse(questionnaire_id=qid, waitlist_id=uuid.UUID(waitlist_id))
        db.session.add(response)
        db.session.flush()

        for question_id, ans_data in answers.items():
            db.session.add(Answer(
                response_id=response.id,
                question_id=uuid.UUID(question_id),
                text_value=ans_data.get("text_value"),
                numeric_value=ans_data.get("numeric_value"),
                array_value=ans_data.get("array_value"),
            ))

        db.session.commit()
        return jsonify({"success": True}), 201
    except Exception as e:
        db.session.rollback()
        logging.error(f"[questionnaires.py] Error details: {e}", exc_info=True)
        print(f"🔴 [questionnaires.py] CRITICAL ERROR:")
        traceback.print_exc()
        error_msg = str(e)
        if "duplicate key value violates unique constraint" in error_msg.lower():
            return jsonify({"error": "You have already completed this questionnaire."}), 400
        return jsonify({"error": error_msg}), 500
