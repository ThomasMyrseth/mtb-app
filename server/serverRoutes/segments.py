import logging
from flask import Blueprint, request, jsonify
from auth.requireSupabaseAuth import requireSupabaseAuth
from db.database import db
from utils.response import list_response, model_response
from db.segments.gets import get_segment, get_segments_ridden_by
from db.segments.inserts import insert_segment, insert_ride_at_segment
from db.segments.schema import SegmentRideSchema, SegmentRideSchema, SegmentSchema, SegmentWithRides

segments = Blueprint('segments', __name__, url_prefix='/segments')

@segments.route('/<segment_id>', methods=['GET'])
@requireSupabaseAuth
def get_segment_route(segment_id):
    try:
        segment = get_segment(db.session, segment_id)
        return model_response(SegmentWithRides.model_validate(segment))
    except Exception as e:
        logging.error(f"Error retrieving segment {segment_id}: {e}")
        return jsonify({"error": str(e)}), 500

@segments.route('/ridden_by/<user_id>', methods=['GET'])
@requireSupabaseAuth
def get_segments_ridden_by_endpoint(user_id):
    try:
        segments = get_segments_ridden_by(db.session, user_id)
        return list_response(segments, SegmentWithRides)
    except Exception as e:
        logging.error(f"Error retrieving segments ridden by user {user_id}: {e}")
        return jsonify({"error": str(e)}), 500

@segments.route('/', methods=['POST'])
@requireSupabaseAuth
def create_segment_route():
    try:
        data = request.json
        segment = data.get('segment')
        segment_ride = data.get('segment_ride')
        segment_data = SegmentSchema.model_validate(segment)
        segment_ride_data = SegmentRideSchema.model_validate(segment_ride)
        new_segment_with_ride :SegmentWithRides = insert_segment(db.session, segment_data, segment_ride_data)
        return model_response(SegmentWithRides.model_validate(new_segment_with_ride), status=201)
    except Exception as e:
        db.session.rollback()
        logging.error(f"Error creating segment: {e}")
        return jsonify({"error": str(e)}), 500
    


