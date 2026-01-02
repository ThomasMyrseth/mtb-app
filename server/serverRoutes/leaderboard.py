from operator import add
import logging
from flask import request, jsonify, Blueprint
from auth.requireSupabaseAuth import requireSupabaseAuth

leaderboard = Blueprint('leaderboard', __name__, url_prefix='/leaderboard')

from db.leaderboard.gets import getLeaderboardEntries, getLeaderboardViewForUser

@leaderboard.route('/', methods=['GET'])
@requireSupabaseAuth
def get_top_leaderboard():
    """Get the leaderboard data for a specific trail"""
    trailId = request.args.get('trail_id')
    limit = request.args.get('limit', 30)

    if not trailId:
        return jsonify({"msg": "Missing trailId"}), 400

    try:
        leaderboard_data = getLeaderboardEntries(trailId, limit, request.uid)

        # Return the structure as-is: {trail, my_entry, my_position, top_entries}
        return jsonify(leaderboard_data), 200

    except Exception as e:
        logging.error(f"Error retrieving leaderboard for trail {trailId}: {e}")
        return jsonify({"msg": "Error retrieving leaderboard", "error": str(e)}), 500
    

@leaderboard.route('/leaderboard-view-for', methods=['GET'])
@requireSupabaseAuth
def get_leaderboard_view_for_user():
    """Get the leaderboard view for a specific user on a specific trail"""
    user_id = request.uid
    limit = request.args.get('limit', 100)
    trail_id = request.args.get('trail_id')

    if not user_id:
        return jsonify({"msg": "Missing user_id"}), 400

    if not trail_id:
        return jsonify({"msg": "Missing trail_id"}), 400

    try:
        leaderboard_view = getLeaderboardViewForUser(user_id, limit, trail_id)
        #print the structure of the data:
        # print(f"✅ Retrieved leaderboard view for user {user_id} on trail {trail_id}: {leaderboard_view}")
        return jsonify(leaderboard_view), 200

    except Exception as e:
        logging.error(f"Error retrieving leaderboard view for user {user_id} on trail {trail_id}: {e}")
        return jsonify({"msg": "Error retrieving leaderboard view", "error": str(e)}), 500