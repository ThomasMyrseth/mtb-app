
from flask import request, jsonify, Blueprint
from flask import request, jsonify
from auth.tokenUtils import requireSupabaseAuth

user = Blueprint('user', __name__, url_prefix='/user')

from db.user.getUser import getUser
@user.route('/me', methods=['GET'])
@requireSupabaseAuth
def getUserRoute():

    userId = request.uid
    
    if not userId:
        return jsonify({"msg": "Missing userId"}), 400
    
    try:
        user = getUser(userId)
        if not user:
            return jsonify({"msg": "User not found"}), 404
        return jsonify(user), 200
    except Exception as e:
        print(f"Error retrieving user: {e}")
        return jsonify({"msg": "Error retrieving user", "error": str(e)}), 500

@user.route('/<target_user_id>', methods=['GET'])
@requireSupabaseAuth
def getSpecificUserRoute(target_user_id):
    """Get a specific user's public profile information"""
    
    try:
        user_profile = getUser(target_user_id)
        if not user_profile:
            return jsonify({"msg": "User not found"}), 404
        return jsonify(user_profile), 200
    except Exception as e:
        print(f"Error retrieving user {target_user_id}: {e}")
        return jsonify({"msg": "Error retrieving user", "error": str(e)}), 500

from db.rides.getRides import getUserPublicRides
@user.route('/<target_user_id>/rides', methods=['GET'])
@requireSupabaseAuth
def getUserRidesRoute(target_user_id):
    """Get a specific user's public rides"""
    
    try:
        rides = getUserPublicRides(target_user_id)
        return jsonify(rides), 200
    except Exception as e:
        print(f"Error retrieving rides for user {target_user_id}: {e}")
        return jsonify({"msg": "Error retrieving user rides", "error": str(e)}), 500


