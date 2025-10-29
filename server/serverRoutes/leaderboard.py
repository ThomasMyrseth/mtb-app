from operator import add
from flask import request, jsonify, Blueprint
from auth.tokenUtils import requireSupabaseAuth

leaderboard = Blueprint('leaderboard', __name__, url_prefix='/leaderboard')

from db.leaderboard.gets import getLeaderboardEntries

@leaderboard.route('/', methods=['GET'])
@requireSupabaseAuth
def get_top_leaderboard():
    """Get the top leaderboard entries for a specific trail"""
    trailId = request.args.get('trail_id')
    limit = request.args.get('limit', 30)
    
    if not trailId:
        return jsonify({"msg": "Missing trailId"}), 400
    
    try:
        leaderboard_entries, user_entry = getLeaderboardEntries(trailId, limit, request.uid)
        
        return jsonify({
            "leaderboard": leaderboard_entries,
            "user_entry": user_entry
        }), 200
        
    except Exception as e:
        print(f"Error retrieving leaderboard for trail {trailId}: {e}")
        return jsonify({"msg": "Error retrieving leaderboard", "error": str(e)}), 500