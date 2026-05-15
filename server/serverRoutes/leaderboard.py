import logging
from flask import request, jsonify, Blueprint
from auth.requireSupabaseAuth import requireSupabaseAuth
from db.leaderboard.schema import LeaderboardEntrySchema, LeaderboardViewForUserSchema
from db.database import db
from db.leaderboard.gets import getLeaderboardEntries, getLeaderboardViewForUser

leaderboard = Blueprint('leaderboard', __name__, url_prefix='/leaderboard')


@leaderboard.route('/', methods=['GET'])
@requireSupabaseAuth
def get_top_leaderboard():
    trailId = request.args.get('trail_id')
    limit = request.args.get('limit', 30)
    if not trailId:
        return jsonify({"msg": "Missing trailId"}), 400

    try:
        leaderboard_data :list[LeaderboardEntrySchema]= getLeaderboardEntries(db.session, trailId, limit, request.uid)
        return jsonify([leaderboard.model_dump(mode='json') for leaderboard in leaderboard_data]), 200
    except Exception as e:
        logging.error(f"Error retrieving leaderboard for trail {trailId}: {e}")
        return jsonify({"msg": "Error retrieving leaderboard", "error": str(e)}), 500
    

@leaderboard.route('/leaderboard-view-for', methods=['GET'])
@requireSupabaseAuth
def get_leaderboard_view_for_user():
    user_id = request.uid
    limit = request.args.get('limit', 100)
    trail_id = request.args.get('trail_id')
    if not user_id:
        return jsonify({"msg": "Missing user_id"}), 400
    if not trail_id:
        return jsonify({"msg": "Missing trail_id"}), 400

    try:
        leaderboard_view :LeaderboardViewForUserSchema= getLeaderboardViewForUser(db.session, user_id, limit, trail_id)
        return jsonify(leaderboard_view.model_dump(mode='json')), 200
    except Exception as e:
        logging.error(f"Error retrieving leaderboard view for user {user_id} on trail {trail_id}: {e}")
        return jsonify({"msg": "Error retrieving leaderboard view", "error": str(e)}), 500