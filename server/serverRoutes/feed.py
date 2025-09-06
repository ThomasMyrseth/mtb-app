from flask import request, jsonify, Blueprint
from flask import request, jsonify
from auth.tokenUtils import requireSupabaseAuth
from db.rides.getRides import getLatestPostsOnPlatform, getFriendsPostsForUser


feed = Blueprint('feed', __name__, url_prefix='/feed')

@feed.route('/my-feed', methods=['GET'])
@requireSupabaseAuth
def getMyFeedRoute():
    userId = request.uid

    print(f"---GET MY FEED FOR USER {userId}---")
    
    if not userId:
        return jsonify({"msg": "Missing userId"}), 400
    
    try:
        # Assuming you have a function to get feed for a user
        myLatestPost, posts = getLatestPostsOnPlatform(userId)

        return jsonify({"myLatestPost": myLatestPost, "posts": posts}), 200  # allow to send an empty list if no feed items found
    except Exception as e:
        print(f"Error retrieving feed: {e}")
        return jsonify({"msg": "Error retrieving feed", "error": str(e)}), 500

@feed.route('/friends-feed', methods=['GET'])
@requireSupabaseAuth
def getFriendsFeedRoute():
    userId = request.uid

    print(f"---GET FRIENDS FEED FOR USER {userId}---")
    
    if not userId:
        return jsonify({"msg": "Missing userId"}), 400
    
    try:
        # Get posts from users that the current user is following
        myLatestPost, friendsPosts = getFriendsPostsForUser(userId)

        return jsonify({"myLatestPost": myLatestPost, "posts": friendsPosts}), 200
    except Exception as e:
        print(f"Error retrieving friends feed: {e}")
        return jsonify({"msg": "Error retrieving friends feed", "error": str(e)}), 500