from flask import request, jsonify, Blueprint
from flask import request, jsonify
import logging
from auth.requireSupabaseAuth import requireSupabaseAuth
from db.user.getUser import getUsersStats
from db.database import db
from db.rides.schema import PostSchema
from db.user.schema import UserSchema, UserStatsSchema
from db.user.updateUser import updateUser
from db.rides.getRides import getUserPublicRides
import os
import tempfile
from db.user.getUser import search_users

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
        user :UserSchema = getUser(db.session, userId)
        if not user:
            logging.warning(f"User {userId} not found in database")
            return jsonify({"msg": "User not found"}), 404
        stats_list = getUsersStats(db.session, [userId])
        user_data = user.model_dump(mode="json")
        if stats_list:
            user_data.update(stats_list[0].model_dump(mode="json"))
        logging.info(f"Successfully retrieved user {userId}")
        return jsonify(user_data), 200
    except Exception as e:
        logging.error(f"Error retrieving user {userId}: {e}")
        return jsonify({"msg": "Error retrieving user", "error": str(e)}), 500

@user.route('/<target_user_id>', methods=['GET'])
@requireSupabaseAuth
def getSpecificUserRoute(target_user_id):
    try:
        user_profile :UserSchema= getUser(db.session, target_user_id)
        if not user_profile:
            return jsonify({"msg": "User not found"}), 404
        stats_list :list[UserStatsSchema]= getUsersStats(db.session, [target_user_id])
        user_data = user_profile.model_dump(mode="json")
        if stats_list:
            user_data.update(stats_list[0].model_dump(mode="json"))
        return jsonify(user_data), 200
    except Exception as e:
        logging.error(f"Error retrieving user {target_user_id}: {e}")
        return jsonify({"msg": "Error retrieving user", "error": str(e)}), 500

@user.route('/<target_user_id>/rides', methods=['GET'])
@requireSupabaseAuth
def getUserRidesRoute(target_user_id):
    try:
        rides :list[PostSchema]= getUserPublicRides(db.session, target_user_id)
        return jsonify(rides), 200
    except Exception as e:
        logging.error(f"Error retrieving rides for user {target_user_id}: {e}")
        return jsonify({"msg": "Error retrieving user rides", "error": str(e)}), 500

@user.route("/", methods=["PUT"])
@requireSupabaseAuth
def updateUserRoute():
    userId = request.uid
    if not userId:
        return jsonify({"msg": "Missing userId"}), 400
    firstname = request.form.get("firstname")
    lastname = request.form.get("lastname")
    email = request.form.get("email")
    bio = request.form.get("bio")
    nationality = request.form.get("nationality")
    location = request.form.get("location")
    unit_system = request.form.get("unit_system", "metric")
    profile_image = request.files.get('profile_image')
    cover_image = request.files.get('cover_image')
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
        updated = updateUser(db.session, userId, firstname=firstname, lastname=lastname, email=email, nationality=nationality, bio=bio, location=location, unit_system=unit_system, profileImage=profileImagePath, coverImage=coverImagePath)
        return jsonify(updated.model_dump(mode="json")), 200
    except Exception as e:
        db.session.rollback()
        logging.error(f"Error updating user {userId}: {e}")
        return jsonify({"msg": "Error updating user", "error": str(e)}), 500
    

@requireSupabaseAuth
@user.route('/search/<query>', methods=['GET'])
def searchUsernamesRoute(query):
    query = query.strip().lower()
    if len(query) < 2:
        return jsonify([])

    try:
        results = search_users(db.session, query)
        return jsonify(results), 200
    except Exception as e:
        logging.error(f"Error searching users with query '{query}': {e}")
        return jsonify({"msg": "Error searching users", "error": str(e)}), 500