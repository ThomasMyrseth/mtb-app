from flask import request, jsonify, Blueprint
import logging
from auth.requireSupabaseAuth import requireSupabaseAuth
from db.followersAndFollowing.queries import get_followers, get_following, follow, unfollow
from db.database import db
from server.db.followersAndFollowing.schema import FollowSchema
from services.notificationService import notify_follow

follow_bp = Blueprint('follow', __name__, url_prefix='/follow')


@follow_bp.route('/followers', methods=['GET'])
@requireSupabaseAuth
def get_my_followers():
    try:
        followers = get_followers(db.session, request.uid)
        return jsonify([follower.model_dump(mode='json') for follower in followers]), 200
    except Exception as e:
        logging.error(f"Error retrieving followers for user {request.uid}: {e}")
        return jsonify({"msg": "Error retrieving followers", "error": str(e)}), 500


@follow_bp.route('/following', methods=['GET'])
@requireSupabaseAuth
def get_my_following():
    try:
        following = get_following(db.session, request.uid)
        return jsonify([f.model_dump(mode='json') for f in following]), 200
    except Exception as e:
        logging.error(f"Error retrieving following for user {request.uid}: {e}")
        return jsonify({"msg": "Error retrieving following", "error": str(e)}), 500


@follow_bp.route('/followers/<user_id>', methods=['GET'])
@requireSupabaseAuth
def get_user_followers(user_id):
    try:
        followers = get_followers(db.session, user_id)
        return jsonify([f.model_dump(mode='json') for f in followers]), 200
    except Exception as e:
        logging.error(f"Error retrieving followers for user {user_id}: {e}")
        return jsonify({"msg": "Error retrieving followers", "error": str(e)}), 500


@follow_bp.route('/following/<user_id>', methods=['GET'])
@requireSupabaseAuth
def get_user_following(user_id):
    try:
        following = get_following(db.session, user_id)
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
        result : FollowSchema = follow(db.session, request.uid, user_to_follow_id)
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

        result = unfollow(db.session, request.uid, user_to_unfollow_id)
        return jsonify(result), 200
    except Exception as e:
        logging.error(f"Error unfollowing user {user_to_unfollow_id}: {e}")
        return jsonify({"msg": "Error unfollowing user", "error": str(e)}), 500


@follow_bp.route('/followers/<follower_id>', methods=['DELETE'])
@requireSupabaseAuth
def remove_follower(follower_id):
    """Remove a specific user from your followers."""
    try:
        result = unfollow(db.session, follower_id, request.uid)
        return jsonify(result), 200
    except Exception as e:
        logging.error(f"Error removing follower {follower_id}: {e}")
        return jsonify({"msg": "Error removing follower", "error": str(e)}), 500
