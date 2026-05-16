import logging
from flask import request, jsonify, Blueprint
from auth.requireSupabaseAuth import requireSupabaseAuth
from db.likes.addLikes import addLikeToPost
from db.likes.removeLikes import removeLikeFromPost
from db.likes.getLikes import getLikesFor
from db.database import db
from db.likes.schema import LikeSchema
from services.notificationService import notify_like
from utils.response import list_response

likes = Blueprint('likes', __name__, url_prefix='/likes')

@likes.route('/<ride_id>', methods=['GET'])
@requireSupabaseAuth
def get_likes(ride_id):
    try:
        likes :list[LikeSchema]= getLikesFor(db.session, ride_id)
        return list_response(likes, LikeSchema)
    except Exception as e:
        logging.error(f"Error getting likes for ride {ride_id}: {e}")
        return jsonify({"error": str(e)}), 500


@likes.route('/', methods=['POST'])
@requireSupabaseAuth
def add_like():
    user_id = request.uid
    post_id = request.json.get('post_id')
    try:
        addLikeToPost(db.session, post_id, user_id)
        notify_like(post_id, user_id)
        return jsonify({"message": "Like added successfully"}), 201
    except Exception as e:
        db.session.rollback()
        logging.error(f"Error liking post {post_id}: {e}")
        return jsonify({"error": str(e)}), 500

@likes.route('/', methods=['DELETE'])
@requireSupabaseAuth
def remove_like():
    user_id = request.uid
    ride_id = request.json.get('ride_id')
    try:
        removeLikeFromPost(db.session, ride_id, user_id)
        return jsonify({"message": "Like removed successfully"}), 200
    except Exception as e:
        db.session.rollback()
        logging.error(f"Error unliking post {ride_id}: {e}")
        return jsonify({"error": str(e)}), 500
