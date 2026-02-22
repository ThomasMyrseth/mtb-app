import re
import logging
from flask import request, jsonify, Blueprint
from auth.requireSupabaseAuth import requireSupabaseAuth

from db.comments.getComments import getCommentsFor
from db.comments.insertComments import insertCommentFor
from db.comments.deleteComments import deleteComment
from db.user.getUser import getUser

comments = Blueprint('comments', __name__, url_prefix='/comments')

@comments.route('/<ride_id>', methods=['GET'])
@requireSupabaseAuth
def get_comments(ride_id):
    try:
        comments = getCommentsFor(ride_id)
    except Exception as e:
        logging.error(f"Error getting comments for ride {ride_id}: {e}")
        return jsonify({"error": str(e)}), 500
    
    # Enrich comments with user data
    enriched_comments = []
    for comment in comments:
        try:
            user = getUser(comment['user_id'])
            enriched_comment = {
                "id": comment['id'],
                "ride_id": comment['ride_id'],
                "user": {
                    user
                },
                "content": comment['content'],
                "created_at": comment['created_at']
            }
            enriched_comments.append(enriched_comment)
        except Exception as e:
            logging.error(f"Error fetching user data for comment {comment['id']}: {e}")
            continue

    return jsonify({"comments": enriched_comments}), 200

    
@comments.route('/', methods=['POST'])
@requireSupabaseAuth
def add_comment():
    user_id = request.uid  # Get user_id from the auth decorator
    ride_id = request.json.get('ride_id')
    comment = request.json.get('comment')
    userName = request.json.get('user_name')
    try:
        res = insertCommentFor(ride_id, user_id, comment, userName)
        
        # Fire-and-forget push notification
        from services.notificationService import notify_comment
        notify_comment(ride_id, user_id, userName)
        
        return jsonify({"success": True}), 201
    except Exception as e:
        logging.error(f"Error adding comment: {e}")
        return jsonify({"error": str(e)}), 500
    

@comments.route('/<comment_id>', methods=['DELETE'])
@requireSupabaseAuth
def delete_comment(comment_id):
    user_id = request.uid  # Get user_id from the auth decorator
    try:
        res = deleteComment(comment_id, user_id)
        return jsonify({"success": True}), 200
    except Exception as e:
        logging.error(f"Error deleting comment {comment_id}: {e}")
        return jsonify({"error": str(e)}), 500