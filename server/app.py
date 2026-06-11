import os
from dotenv import load_dotenv

env = os.getenv("FLASK_ENV", "prod").lower()
load_dotenv(f".env.{env}")
print("LOADED ENV: ", env)

from flask import Flask, jsonify
from flask_cors import CORS
from flask_jwt_extended import JWTManager, jwt_required, get_jwt_identity
from authlib.integrations.flask_client import OAuth
from serverRoutes.auth import authBP
from serverRoutes.user import user
from serverRoutes.rides import ride
from serverRoutes.feed import feed
from serverRoutes.follows import follow_bp
from serverRoutes.trails import trails
from serverRoutes.likes import likes
from serverRoutes.comments import comments
from serverRoutes.leaderboard import leaderboard
from serverRoutes.hello import hello
from serverRoutes.notifications import notifications_bp
from serverRoutes.waitlist import waitlist_bp
from serverRoutes.questionnaires import questionnaires_bp
from serverRoutes.admin_questionnaires import admin_questionnaires_bp
from serverRoutes.cloudTasks import tasks_bp
from serverRoutes.gear import gear_bp
from serverRoutes.segments import segments
from serverRoutes.competitions import competitions_bp
from extensions import limiter
from db.database import db as _db
app = Flask(__name__)


@app.teardown_appcontext
def shutdown_session(exception=None):
    _db.session.remove()
CORS(app)
limiter.init_app(app)

#add url paths
app.register_blueprint(authBP)
app.register_blueprint(user)
app.register_blueprint(ride)
app.register_blueprint(feed)
app.register_blueprint(follow_bp)
app.register_blueprint(trails)
app.register_blueprint(likes)
app.register_blueprint(comments)
app.register_blueprint(leaderboard)
app.register_blueprint(hello)
app.register_blueprint(notifications_bp)
app.register_blueprint(waitlist_bp)
app.register_blueprint(questionnaires_bp)
app.register_blueprint(admin_questionnaires_bp)
app.register_blueprint(tasks_bp)
app.register_blueprint(gear_bp)
app.register_blueprint(segments)
app.register_blueprint(competitions_bp)

GOOGLE_CLIENT_ID = os.getenv("GOOGLE_CLIENT_ID")
GOOGLE_CLIENT_SECRET = os.getenv("GOOGLE_CLIENT_SECRET")
APPLE_SERVICE_ID = os.getenv("APPLE_SERVICE_ID")
APPLE_CLIENT_SECRET = os.getenv("APPLE_CLIENT_SECRET")
oauth = OAuth(app)

# OAuth configuration
oauth.register(
    name='google',
    client_id=GOOGLE_CLIENT_ID,
    client_secret=GOOGLE_CLIENT_SECRET,
    access_token_url='https://oauth2.googleapis.com/token',
    authorize_url='https://accounts.google.com/o/oauth2/auth',
    client_kwargs={'scope': 'openid email profile'},
)

oauth.register(
    name='apple',
    client_id=APPLE_SERVICE_ID,
    client_secret=APPLE_CLIENT_SECRET,  # Signed JWT created with your Apple key
    authorize_url='https://appleid.apple.com/auth/authorize',
    access_token_url='https://appleid.apple.com/auth/token',
    client_kwargs={
        'scope': 'name email',
        'response_mode': 'form_post'
    },
)

@app.route("/me")
def me():
    identity = get_jwt_identity()
    return jsonify(email=identity)


if __name__ == "__main__":
    port = int(os.getenv("PORT", 8080))
    app.run(host="0.0.0.0", port=port, debug=env=="dev")  # Bind to all interfaces