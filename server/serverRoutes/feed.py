from flask import request, jsonify, Blueprint
from flask import request, jsonify
from auth.tokenUtils import requireSupabaseAuth
from db.rides.getRides import getLatestPostsOnPlatform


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