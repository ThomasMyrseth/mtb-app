from flask import Blueprint, request, jsonify
from db.createClient import get_supabase

questionnaires_bp = Blueprint('questionnaires', __name__)

@questionnaires_bp.route("/questionnaires/<questionnaire_id>", methods=["GET"])
def get_questionnaire(questionnaire_id):
    supabase = get_supabase()
    
    # Get the questionnaire
    q_res = supabase.table("questionnaires").select("*").eq("id", questionnaire_id).eq("active", True).execute()
    if not q_res.data:
        return jsonify({"error": "Questionnaire not found or inactive"}), 404
        
    questionnaire = q_res.data[0]
    
    # Get the questions
    questions_res = supabase.table("questions").select("*").eq("questionnaire_id", questionnaire_id).order("order_index").execute()
    
    return jsonify({
        "questionnaire": questionnaire,
        "questions": questions_res.data
    }), 200

@questionnaires_bp.route("/questionnaires/<questionnaire_id>/responses", methods=["POST"])
def submit_response(questionnaire_id):
    supabase = get_supabase()
    data = request.get_json(silent=True) or {}
    
    waitlist_id = data.get("waitlist_id")
    answers = data.get("answers") # dict of question_id -> { text_value, numeric_value, array_value }
    
    if not waitlist_id or not answers:
        return jsonify({"error": "Missing waitlist_id or answers"}), 400
        
    try:
        # Create response
        res = supabase.table("questionnaire_responses").insert({
            "questionnaire_id": questionnaire_id,
            "waitlist_id": waitlist_id
        }).execute()
        
        response_id = res.data[0]["id"]
        
        # Prepare answers for insertion
        answers_to_insert = []
        for question_id, ans_data in answers.items():
            answers_to_insert.append({
                "response_id": response_id,
                "question_id": question_id,
                "text_value": ans_data.get("text_value"),
                "numeric_value": ans_data.get("numeric_value"),
                "array_value": ans_data.get("array_value")
            })
            
        if answers_to_insert:
            supabase.table("answers").insert(answers_to_insert).execute()
            
        return jsonify({"success": True}), 201
    except Exception as e:
        import logging
        import traceback
        logging.error(f"[questionnaires.py] Error details: {e}", exc_info=True)
        print(f"🔴 [questionnaires.py] CRITICAL ERROR:")
        traceback.print_exc()
        error_msg = str(e)
        if "duplicate key value violates unique constraint" in error_msg.lower():
            return jsonify({"error": "You have already completed this questionnaire."}), 400
        return jsonify({"error": error_msg}), 500
