import re
import logging
from flask import request, jsonify, Blueprint
from auth.requireSupabaseAuth import requireSupabaseAuth

from db.comments.getComments import getCommentsFor
from db.comments.insertComments import insertCommentFor
from db.comments.deleteComments import deleteComment
from db.user.getUser import getUser
from db.database import db
from db.comments.schema import CommentSchema
from services.notificationService import notify_comment

comments = Blueprint('comments', __name__, url_prefix='/comments')

@comments.route('/<ride_id>', methods=['GET'])
@requireSupabaseAuth
def get_comments(ride_id):
    try:
        comments: list[CommentSchema] = getCommentsFor(db.session, ride_id)
        return jsonify({"comments": comments}), 200
    except Exception as e:
        logging.error(f"Error getting comments for ride {ride_id}: {e}")
        return jsonify({"error": str(e)}), 500



    
@comments.route('/', methods=['POST'])
@requireSupabaseAuth
def add_comment():
    user_id = request.uid  # Get user_id from the auth decorator
    ride_id = request.json.get('ride_id')
    comment = request.json.get('comment')
    userName = request.json.get('user_name')
    try:
        insertCommentFor(db.session, ride_id, user_id, comment, userName)
        notify_comment(ride_id, user_id, userName)
        return jsonify({"success": True}), 201
    except Exception as e:
        db.session.rollback()
        logging.error(f"Error adding comment: {e}")
        return jsonify({"error": str(e)}), 500


@comments.route('/<comment_id>', methods=['DELETE'])
@requireSupabaseAuth
def delete_comment(comment_id):
    user_id = request.uid
    try:
        deleteComment(db.session, comment_id, user_id)
        return jsonify({"success": True}), 200
    except Exception as e:
        db.session.rollback()
        logging.error(f"Error deleting comment {comment_id}: {e}")
        return jsonify({"error": str(e)}), 500