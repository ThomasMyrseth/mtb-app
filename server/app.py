from flask import Flask, jsonify
from flask_cors import CORS
from flask_jwt_extended import JWTManager, jwt_required, get_jwt_identity
import os
from serverRoutes.auth import authBP

app = Flask(__name__)


#get the env values
JWT_SECRET_KEY = os.getenv("JWT_SECRET_KEY")

app.config["JWT_SECRET_KEY"] = JWT_SECRET_KEY
CORS(app)
jwt = JWTManager(app)

#add url paths
app.register_blueprint(authBP)




@app.route("/me")
@jwt_required()
def me():
    identity = get_jwt_identity()
    return jsonify(email=identity)