from flask import request, jsonify, Blueprint
import logging
from auth.requireSupabaseAuth import requireSupabaseAuth

from db.database import Database
from db.followersAndFollowing.queries import get_followers, get_following, follow, unfollow

follow_bp = Blueprint('follow', __name__, url_prefix='/follow')
_db = Database()


@follow_bp.route('/followers', methods=['GET'])
@requireSupabaseAuth
def get_my_followers():
    try:
        with _db.Session() as session:
            followers = get_followers(session, request.uid)
        return jsonify([f.model_dump(mode='json') for f in followers]), 200
    except Exception as e:
        logging.error(f"Error retrieving followers for user {request.uid}: {e}")
        return jsonify({"msg": "Error retrieving followers", "error": str(e)}), 500


@follow_bp.route('/following', methods=['GET'])
@requireSupabaseAuth
def get_my_following():
    try:
        with _db.Session() as session:
            following = get_following(session, request.uid)
        return jsonify([f.model_dump(mode='json') for f in following]), 200
    except Exception as e:
        logging.error(f"Error retrieving following for user {request.uid}: {e}")
        return jsonify({"msg": "Error retrieving following", "error": str(e)}), 500


@follow_bp.route('/followers/<user_id>', methods=['GET'])
@requireSupabaseAuth
def get_user_followers(user_id):
    try:
        with _db.Session() as session:
            followers = get_followers(session, user_id)
        return jsonify([f.model_dump(mode='json') for f in followers]), 200
    except Exception as e:
        logging.error(f"Error retrieving followers for user {user_id}: {e}")
        return jsonify({"msg": "Error retrieving followers", "error": str(e)}), 500


@follow_bp.route('/following/<user_id>', methods=['GET'])
@requireSupabaseAuth
def get_user_following(user_id):
    try:
        with _db.Session() as session:
            following = get_following(session, user_id)
        return jsonify([f.model_dump(mode='json') for f in following]), 200
    except Exception as e:
        logging.error(f"Error retrieving following for user {user_id}: {e}")
        return jsonify({"msg": "Error retrieving following", "error": str(e)}), 500


@follow_bp.route('/follow', methods=['POST'])
@requireSupabaseAuth
def follow_user():
    user_to_follow_id = None
    try:
        data = request.get_json()
        user_to_follow_id = data.get('user_id')
        if not user_to_follow_id:
            return jsonify({"msg": "user_id is required"}), 400

        with _db.Session() as session:
            result = follow(session, request.uid, user_to_follow_id)

        from services.notificationService import notify_follow
        notify_follow(request.uid, user_to_follow_id)

        return jsonify({"msg": "Successfully followed user", "relationship": result.model_dump(mode='json')}), 201
    except ValueError as e:
        return jsonify({"msg": str(e)}), 400
    except Exception as e:
        logging.error(f"Error following user {user_to_follow_id}: {e}")
        return jsonify({"msg": "Error following user", "error": str(e)}), 500


@follow_bp.route('/unfollow', methods=['DELETE'])
@requireSupabaseAuth
def unfollow_user():
    user_to_unfollow_id = None
    try:
        data = request.get_json()
        user_to_unfollow_id = data.get('user_id')
        if not user_to_unfollow_id:
            return jsonify({"msg": "user_id is required"}), 400

        with _db.Session() as session:
            result = unfollow(session, request.uid, user_to_unfollow_id)
        return jsonify(result), 200
    except Exception as e:
        logging.error(f"Error unfollowing user {user_to_unfollow_id}: {e}")
        return jsonify({"msg": "Error unfollowing user", "error": str(e)}), 500


@follow_bp.route('/followers/<follower_id>', methods=['DELETE'])
@requireSupabaseAuth
def remove_follower(follower_id):
    """Remove a specific user from your followers."""
    try:
        with _db.Session() as session:
            result = unfollow(session, follower_id, request.uid)
        return jsonify(result), 200
    except Exception as e:
        logging.error(f"Error removing follower {follower_id}: {e}")
        return jsonify({"msg": "Error removing follower", "error": str(e)}), 500
