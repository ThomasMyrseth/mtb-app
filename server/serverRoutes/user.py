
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
    


