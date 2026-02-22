from flask import request, jsonify, Blueprint
import logging
from auth.requireSupabaseAuth import requireSupabaseAuth

from db.followersAndFollowing.getFollowers import getFollowersOf
from db.followersAndFollowing.getFollowing import getFollowersOf as getFollowingOf
from db.followersAndFollowing.addFollower import addFollower
from db.followersAndFollowing.addFollowing import addFollowing
from db.followersAndFollowing.removeFollower import removeFollower
from db.followersAndFollowing.removeFollowing import removeFollowing

follow = Blueprint('follow', __name__, url_prefix='/follow')
@follow.route('/followers', methods=['GET'])
@requireSupabaseAuth
def get_followers():
    try:
        user_id = request.uid  # Get user_id from the auth decorator
        followers = getFollowersOf(user_id)
        if followers is None:
            raise ValueError("Followers data is None")
        return jsonify(followers), 200
    except Exception as e:
        logging.error(f"Error retrieving followers for user {request.uid}: {e}")
        return jsonify({"msg": "Error retrieving followers", "error": str(e)}), 500

@follow.route('/following/<user_id>', methods=['GET'])
@requireSupabaseAuth
def get_following(user_id):
    try:
        following = getFollowingOf(user_id)
        if following is None:
            raise ValueError("Following data is None")
        return jsonify(following), 200
    except Exception as e:
        logging.error(f"Error retrieving following for user {request.uid}: {e}")
        return jsonify({"msg": "Error retrieving following", "error": str(e)}), 500

@follow.route('/follow', methods=['POST'])
@requireSupabaseAuth
def follow_user():
    try:
        user_id = request.uid  # The user doing the following
        data = request.get_json()
        user_to_follow_id = data.get('user_id')
        
        if not user_to_follow_id:
            return jsonify({"msg": "user_id is required"}), 400
        
        result = addFollowing(user_id, user_to_follow_id)
        
        # Fire-and-forget push notification
        from services.notificationService import notify_follow
        notify_follow(user_id, user_to_follow_id)
        
        return jsonify({
            "msg": "Successfully followed user",
            "relationship": result
        }), 201

    except Exception as e:
        logging.error(f"Error following user {user_to_follow_id}: {e}")
        return jsonify({"msg": "Error following user", "error": str(e)}), 500

@follow.route('/unfollow', methods=['DELETE'])
@requireSupabaseAuth
def unfollow_user():
    try:
        user_id = request.uid  # The user doing the unfollowing
        data = request.get_json()
        user_to_unfollow_id = data.get('user_id')
        
        if not user_to_unfollow_id:
            return jsonify({"msg": "user_id is required"}), 400
        
        result = removeFollowing(user_id, user_to_unfollow_id)
        return jsonify(result), 200

    except Exception as e:
        logging.error(f"Error unfollowing user {user_to_unfollow_id}: {e}")
        return jsonify({"msg": "Error unfollowing user", "error": str(e)}), 500

@follow.route('/followers/<follower_id>', methods=['DELETE'])
@requireSupabaseAuth
def remove_follower(follower_id):
    """Remove a specific follower (block/remove them from following you)"""
    try:
        user_id = request.uid  # The user being followed (removing their follower)
        
        result = removeFollower(follower_id, user_id)
        return jsonify(result), 200

    except Exception as e:
        logging.error(f"Error removing follower {follower_id}: {e}")
        return jsonify({"msg": "Error removing follower", "error": str(e)}), 500

# Additional utility routes
@follow.route('/followers/<target_user_id>', methods=['GET'])
@requireSupabaseAuth
def get_user_followers(target_user_id):
    """Get followers of a specific user (public endpoint)"""
    try:
        followers = getFollowersOf(target_user_id)
        if followers is None:
            raise ValueError("Followers data is None")
        return jsonify(followers), 200
    except Exception as e:
        logging.error(f"Error retrieving user followers for {target_user_id}: {e}")
        return jsonify({"msg": "Error retrieving user followers", "error": str(e)}), 500

@follow.route('/following/<target_user_id>', methods=['GET'])
@requireSupabaseAuth
def get_user_following(target_user_id):
    """Get who a specific user is following (public endpoint)"""
    try:
        following = getFollowingOf(target_user_id)
        if following is None:
            raise ValueError("Following data is None")
        return jsonify(following), 200
    except Exception as e:
        logging.error(f"Error retrieving user following for {target_user_id}: {e}")
        return jsonify({"msg": "Error retrieving user following", "error": str(e)}), 500