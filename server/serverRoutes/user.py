
from math import degrees
from flask import request, jsonify, Blueprint
from flask import request, jsonify
import logging
from auth.requireSupabaseAuth import requireSupabaseAuth

user = Blueprint('user', __name__, url_prefix='/user')

from db.user.getUser import getUser
@user.route('/me', methods=['GET'])
@requireSupabaseAuth
def getUserRoute():

    userId = request.uid

    if not userId:
        return jsonify({"msg": "Missing userId"}), 400

    try:
        logging.info(f"Fetching user data for userId: {userId}")
        user = getUser(userId)
        if not user:
            logging.warning(f"User {userId} not found in database")
            return jsonify({"msg": "User not found"}), 404
            
        # Add stats
        from db.user.userStats import getUsersStats
        stats_map = getUsersStats([userId])
        if userId in stats_map:
            user.update(stats_map[userId])
            
        logging.info(f"Successfully retrieved user {userId}")
        return jsonify(user), 200
    except Exception as e:
        logging.error(f"Error retrieving user {userId}: {e}")
        return jsonify({"msg": "Error retrieving user", "error": str(e)}), 500

@user.route('/<target_user_id>', methods=['GET'])
@requireSupabaseAuth
def getSpecificUserRoute(target_user_id):
    """Get a specific user's public profile information"""
    
    try:
        user_profile = getUser(target_user_id)
        if not user_profile:
            return jsonify({"msg": "User not found"}), 404
            
        from db.user.userStats import getUsersStats
        stats_map = getUsersStats([target_user_id])
        if target_user_id in stats_map:
            user_profile.update(stats_map[target_user_id])
            
        return jsonify(user_profile), 200
    except Exception as e:
        logging.error(f"Error retrieving user {target_user_id}: {e}")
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
        logging.error(f"Error retrieving rides for user {target_user_id}: {e}")
        return jsonify({"msg": "Error retrieving user rides", "error": str(e)}), 500

from db.user.updateUser import updateUser
@user.route("/", methods=["PUT"])
@requireSupabaseAuth
def updateUserRoute():
    """Update the current user's profile information"""
    userId = request.uid
    if not userId:
        return jsonify({"msg": "Missing userId"}), 400

    # Use request.form for multipart data instead of request.json
    firstname = request.form.get("firstname")
    lastname = request.form.get("lastname")
    email = request.form.get("email")
    bio = request.form.get("bio")
    nationality = request.form.get("nationality")
    location = request.form.get("location")
    unit_system = request.form.get("unit_system", "metric")
    profile_image = request.files.get('profile_image')
    cover_image = request.files.get('cover_image')

    import os
    import tempfile

    profileImagePath = None
    if profile_image:
        temp_dir = tempfile.gettempdir()
        filename = f"{userId}_profile_{profile_image.filename}"
        profileImagePath = os.path.join(temp_dir, filename)
        profile_image.save(profileImagePath)

    coverImagePath = None
    if cover_image:
        temp_dir = tempfile.gettempdir()
        filename = f"{userId}_cover_{cover_image.filename}"
        coverImagePath = os.path.join(temp_dir, filename)
        cover_image.save(coverImagePath)

    try:
        # Update user information in the database
        updateUser(userId, firstname=firstname, lastname=lastname, email=email, nationality=nationality, bio=bio, location=location, unit_system=unit_system, profileImage=profileImagePath, coverImage=coverImagePath)
        return jsonify({"msg": "User updated successfully"}), 200
    except Exception as e:
        logging.error(f"Error updating user {userId}: {e}")
        return jsonify({"msg": "Error updating user", "error": str(e)}), 500
    

from db.user.searchUsernames import search_users
@requireSupabaseAuth
@user.route('/search/<query>', methods=['GET'])
def searchUsernamesRoute(query):
    """Search for users by username or name"""

    q = query.strip().lower()
    if len(q) < 2:
        return jsonify([])

    try:
        results = search_users(q)
        return jsonify(results), 200
    except Exception as e:
        logging.error(f"Error searching users with query '{q}': {e}")
        return jsonify({"msg": "Error searching users", "error": str(e)}), 500