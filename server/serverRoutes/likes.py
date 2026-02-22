from operator import add
import logging
from flask import request, jsonify, Blueprint
from auth.requireSupabaseAuth import requireSupabaseAuth

likes = Blueprint('likes', __name__, url_prefix='/likes')

from db.likes.getLikes import getLikesFor
@likes.route('/<ride_id>', methods=['GET'])
@requireSupabaseAuth
def get_likes(ride_id):
    try:
        likes = getLikesFor(ride_id)
        return jsonify(likes), 200
    except Exception as e:
        logging.error(f"Error getting likes for ride {ride_id}: {e}")
        return jsonify({"error": str(e)}), 500
    
from db.likes.addLikes import addLikeToPost
from db.likes.removeLikes import removeLikeFromPost
@likes.route('/', methods=['POST'])
@requireSupabaseAuth
def add_like():
    user_id = request.uid  # Get user_id from the auth decorator
    post_id = request.json.get('post_id')
    try:
        res = addLikeToPost(post_id, user_id)
        
        # Fire-and-forget push notification
        from services.notificationService import notify_like
        notify_like(post_id, user_id)
        
        return jsonify(res), 201
    except Exception as e:
        logging.error(f"Error liking post {post_id}: {e}")
        return jsonify({"error": str(e)}), 500

@likes.route('/', methods=['DELETE'])
@requireSupabaseAuth
def remove_like():
    user_id = request.uid  # Get user_id from the auth decorator
    ride_id = request.json.get('ride_id')
    try:
        res = removeLikeFromPost(ride_id, user_id)
        return jsonify(res), 200
    except Exception as e:
        logging.error(f"Error unliking post {ride_id}: {e}")
        return jsonify({"error": str(e)}), 500