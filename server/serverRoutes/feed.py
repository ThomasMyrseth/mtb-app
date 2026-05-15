from typing import Optional

from flask import request, jsonify, Blueprint
from flask import request, jsonify
import logging
from auth.requireSupabaseAuth import requireSupabaseAuth
from db.rides.getRides import getLatestPostsOnPlatform, getFriendsPostsForUser, getMyRides
from db.database import db

feed = Blueprint('feed', __name__, url_prefix='/feed')

@feed.route('/my-feed', methods=['GET'])
@requireSupabaseAuth
def getMyFeedRoute():
    userId = request.uid    
    if not userId:
        return jsonify({"msg": "Missing userId"}), 400
    
    try:
        myLatestPost, posts = getLatestPostsOnPlatform(db.session, userId)
        return jsonify({"myLatestPost": myLatestPost, "posts": posts}), 200
    except Exception as e:
        logging.error(f"Error retrieving feed for user {userId}: {e}")
        return jsonify({"msg": "Error retrieving feed", "error": str(e)}), 500

@feed.route('/friends-feed', methods=['GET'])
@requireSupabaseAuth
def getFriendsFeedRoute():
    userId = request.uid
    if not userId:
        return jsonify({"msg": "Missing userId"}), 400
    
    try:
        myLatestPost, friendsPosts = getFriendsPostsForUser(db.session, userId)
        return jsonify({"myLatestPost": myLatestPost, "posts": friendsPosts}), 200
    except Exception as e:
        logging.error(f"Error retrieving friends feed for user {userId}: {e}")
        return jsonify({"msg": "Error retrieving friends feed", "error": str(e)}), 500
    

@feed.route('/my-posts', methods=['GET'])
@requireSupabaseAuth
def getMyPostsRoute():
    userId = request.uid
    if not userId:
        return jsonify({"msg": "Missing userId"}), 400

    try:
        posts = getMyRides(db.session, userId)
        return posts, 200
    except Exception as e:
        logging.error(f"Error retrieving my posts for user {userId}: {e}")
        return jsonify({"msg": "Error retrieving my posts", "error": str(e)}), 500