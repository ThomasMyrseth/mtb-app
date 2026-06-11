import logging
import uuid
from datetime import datetime
from flask import Blueprint, request, jsonify
from auth.requireSupabaseAuth import requireSupabaseAuth
from db.database import db
from utils.response import model_response
from db.competitions.gets import get_competition, get_my_competitions
from db.competitions.inserts import create_competition, create_competition_entry, link_ride_to_entry

competitions_bp = Blueprint('competitions', __name__, url_prefix='/competitions')


@competitions_bp.route('/', methods=['POST'])
@requireSupabaseAuth
def create_competition_endpoint():
    try:
        data = request.json
        competition = create_competition(
            db=db.session,
            segment_id=uuid.UUID(data['segment_id']),
            created_by=uuid.UUID(request.uid),
            name=data['name'],
            description=data.get('description'),
            starts_at=datetime.fromisoformat(data['starts_at']),
            ends_at=datetime.fromisoformat(data['ends_at']),
        )
        return model_response(competition, status=201)
    except Exception as e:
        db.session.rollback()
        logging.error(f"Error creating competition: {e}")
        return jsonify({"error": str(e)}), 500


@competitions_bp.route('/my', methods=['GET'])
@requireSupabaseAuth
def get_my_competitions_endpoint():
    try:
        result = get_my_competitions(db.session, request.uid)
        return model_response(result)
    except Exception as e:
        logging.error(f"Error fetching my competitions: {e}")
        return jsonify({"error": str(e)}), 500


@competitions_bp.route('/<competition_id>', methods=['GET'])
@requireSupabaseAuth
def get_competition_endpoint(competition_id):
    try:
        competition = get_competition(db.session, uuid.UUID(competition_id), request.uid)
        if not competition:
            return jsonify({"error": "Competition not found"}), 404
        return model_response(competition)
    except Exception as e:
        logging.error(f"Error fetching competition {competition_id}: {e}")
        return jsonify({"error": str(e)}), 500


@competitions_bp.route('/<competition_id>/entries', methods=['POST'])
@requireSupabaseAuth
def submit_entry(competition_id):
    try:
        data = request.json
        entry = create_competition_entry(
            db=db.session,
            competition_id=uuid.UUID(competition_id),
            user_id=uuid.UUID(request.uid),
            start_time=datetime.fromisoformat(data['start_time']),
            end_time=datetime.fromisoformat(data['end_time']),
        )
        return model_response(entry, status=201)
    except Exception as e:
        db.session.rollback()
        logging.error(f"Error submitting competition entry: {e}")
        return jsonify({"error": str(e)}), 500


@competitions_bp.route('/<competition_id>/entries/<entry_id>', methods=['PATCH'])
@requireSupabaseAuth
def link_ride_endpoint(competition_id, entry_id):
    try:
        data = request.json
        ride_id = uuid.UUID(data['ride_id']) if data.get('ride_id') else None
        segment_ride_id = uuid.UUID(data['segment_ride_id']) if data.get('segment_ride_id') else None
        entry = link_ride_to_entry(db.session, uuid.UUID(entry_id), ride_id, segment_ride_id)
        if not entry:
            return jsonify({"error": "Entry not found"}), 404
        return model_response(entry)
    except Exception as e:
        db.session.rollback()
        logging.error(f"Error linking ride to competition entry: {e}")
        return jsonify({"error": str(e)}), 500
