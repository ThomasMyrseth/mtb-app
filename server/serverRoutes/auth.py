
from flask import request, jsonify, Blueprint
from flask import request, jsonify
from auth.tokenUtils import requireFirebaseAuth

authBP = Blueprint('auth', __name__, url_prefix='/auth')




from db.user.insertNewUser import insertNewUser
from db.user.getUser import getUserByEmail
@authBP.route('/register', methods=['POST'])
@requireFirebaseAuth
def registerNewUserRoute(): #user is passed from the requireFirebaseAuth decorator

    data = request.get_json()
    firstname = data.get("firstname")
    lastname = data.get("lastname")
    nationality = data.get("nationality")

    userId = request.uid
    email = request.email
    if not userId or not email or not firstname or not lastname:
        return jsonify({"msg": "Missing required fields"}), 400

    #check if user already exists
    try:
        existingUser = getUserByEmail(email)
        if existingUser:
            print(f"User already exists with email: {email}")
            return jsonify({"msg": "User already exists"}), 400
    except Exception as e:
        print(f"Error checking user existence: {e}")
        return jsonify({"msg": "Error checking user existence", "error": str(e)}), 500
    
    #insert new user
    try:
        response = insertNewUser(userId, email, firstname, lastname, nationality or '')
        print(f"Response from insertNewUser: {response}")
        if not response:
            print(f"Error inserting new user: {response.error}")
            return jsonify({"msg": "Error inserting new user", "error": response.error}), 500
    except Exception as e:
        print(f"Error inserting new user: {e}")
        return jsonify({"msg": "Error inserting new user", "error": str(e)}), 500
    
    return jsonify({"msg": "User registered successfully"}), 200
    

from db.user.getUser import getUser
@authBP.route('/get-user', methods=['GET'])
@requireFirebaseAuth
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