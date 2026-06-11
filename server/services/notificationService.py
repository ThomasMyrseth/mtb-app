import os
import time
import jwt
import httpx
from db.database import db
from db.notifications.queries import get_tokens_for_user, insert_notification, get_all_push_tokens
from sqlalchemy import select
from db.rides.database import Ride
from db.user.getUser import getUser
from sqlalchemy import select
from db.rides.database import Ride
from db.user.getUser import getUser
from db.user.getUser import getUser
from db.followersAndFollowing.queries import get_followers
from db.user.schema import UserSchema

APPLE_AUTH_KEY_PATH = os.path.join(os.path.dirname(__file__), '..', 'AuthKey.p8')
APPLE_KEY_ID = os.getenv("APPLE_KEY_ID")
APPLE_TEAM_ID = os.getenv("APPLE_TEAM_ID")
APPLE_BUNDLE_ID = os.getenv("APPLE_BUNDLE_ID")

if not APPLE_AUTH_KEY_PATH or not APPLE_KEY_ID or not APPLE_TEAM_ID or not APPLE_BUNDLE_ID:
    print("Missing Apple notification configuration")
    print("APPLE_AUTH_KEY_PATH", APPLE_AUTH_KEY_PATH)
    print("APPLE_KEY_ID", APPLE_KEY_ID)
    print("APPLE_TEAM_ID", APPLE_TEAM_ID)
    print("APPLE_BUNDLE_ID", APPLE_BUNDLE_ID)
    exit(1)

class SimpleAPNsClient:
    def __init__(self, auth_key_path: str, key_id: str, team_id: str):
        self.key_id = key_id
        self.team_id = team_id
        with open(auth_key_path, 'r') as f:
            self.auth_key = f.read()

        use_sandbox_env = os.getenv("APPLE_USE_SANDBOX", "false").lower() == "true"
        self.prod_url = "https://api.push.apple.com"
        self.sandbox_url = "https://api.sandbox.push.apple.com"

        self.primary_url = self.sandbox_url if use_sandbox_env else self.prod_url
        self.fallback_url = self.prod_url if use_sandbox_env else self.sandbox_url

        self.client = httpx.Client(http2=True)
        self._jwt_token = None
        self._jwt_issued_at = 0

    def _get_token(self):
        now = time.time()
        if self._jwt_token is None or (now - self._jwt_issued_at) > 2700:
            self._jwt_token = jwt.encode(
                {"iss": self.team_id, "iat": int(now)},
                self.auth_key,
                algorithm="ES256",
                headers={"kid": self.key_id}
            )
            if isinstance(self._jwt_token, bytes):
                self._jwt_token = self._jwt_token.decode('utf-8')
            self._jwt_issued_at = now
        return self._jwt_token

    def send_notification(self, device_token: str, payload_dict: dict, topic: str):
        headers = {
            "apns-topic": topic,
            "apns-push-type": "alert",
            "apns-priority": "10",
            "authorization": f"bearer {self._get_token()}"
        }
        res = self.client.post(
            f"{self.primary_url}/3/device/{device_token}",
            headers=headers,
            json=payload_dict
        )
        if res.status_code == 400:
            try:
                error_data = res.json()
            except Exception:
                error_data = {"reason": "Unknown"}

            if error_data.get("reason") == "BadDeviceToken":
                print(f"APNs primary env returned BadDeviceToken. Trying fallback env...")
                res = self.client.post(
                    f"{self.fallback_url}/3/device/{device_token}",
                    headers=headers,
                    json=payload_dict
                )

        if res.status_code != 200:
            raise Exception(f"APNs Error: {res.status_code} {res.text}")
        return res

def get_apns_client():
    if not os.path.exists(APPLE_AUTH_KEY_PATH):
        print("APNs Auth Key not found at", APPLE_AUTH_KEY_PATH)
        return None
    try:
        return SimpleAPNsClient(APPLE_AUTH_KEY_PATH, APPLE_KEY_ID, APPLE_TEAM_ID)
    except Exception as e:
        print("Error initializing APNs Client:", e)
        return None

def send_push_notification(user_id: str, title: str, body: str, custom_data: dict = None):
    try:
        tokens = get_tokens_for_user(db.session, user_id)

        if not tokens:
            print(f"No tokens found for user: {user_id}")
            return False

        client = get_apns_client()
        if not client:
            return False

        payload = {
            "aps": {
                "alert": {
                    "title": title,
                    "body": body
                }
            }
        }
        if custom_data:
            payload.update(custom_data)

        success = True
        for token in tokens:
            try:
                client.send_notification(token, payload, topic=APPLE_BUNDLE_ID)
                print(f"Sent push notification to {user_id} token {token[-4:]}")
            except Exception as e:
                print(f"Failed to send to token {token[-4:]}: {repr(e)}")
                success = False

        insert_notification(
            db.session,
            user_id=user_id,
            type=custom_data.get("type", "general") if custom_data else "general",
            title=title,
            body=body,
            data_json=custom_data,
        )

        return success
    except Exception as e:
        import traceback
        print(f"Error in send_push_notification:")
        traceback.print_exc()
        return False

# ==========================================
# Centralized Notification Triggers
# ==========================================

def notify_like(post_id: str, actor_id: str):
    try:
        row = db.session.execute(
            select(Ride.user_id).where(Ride.id == post_id)
        ).scalar_one_or_none()
        if row and row != actor_id:
            actor :UserSchema= getUser(db.session, actor_id)
            actor_name = actor.firstname + " " + actor.lastname if actor else "Someone"
            send_push_notification(str(row), "New Like", f"{actor_name} liked your post!", {"type": "like", "ride_id": post_id})
    except Exception as e:
        print(f"Failed to send push notification for like: {e}")

def notify_comment(post_id: str, actor_id: str, actor_name: str):
    try:
        row = db.session.execute(
            select(Ride.user_id).where(Ride.id == post_id)
        ).scalar_one_or_none()
        if row and str(row) != actor_id:
            send_push_notification(str(row), "New Comment", f"{actor_name} commented on your post!", {"type": "comment", "ride_id": post_id})
    except Exception as e:
        print(f"Failed to send push notification for comment: {e}")

def notify_follow(actor_id: str, target_id: str):
    try:

        actor :UserSchema= getUser(db.session, actor_id)
        actor_name = actor.firstname + " " + actor.lastname if actor else "Someone"
        send_push_notification(target_id, "New Follower", f"{actor_name} started following you!", {"type": "follow", "user_id": actor_id})
    except Exception as e:
        print(f"Failed to send push notification for follow: {e}")

def notify_trails_need_mapping(user_id: str, ride_id: str):
    try:
        send_push_notification(
            user_id,
            "Trails need mapping",
            "Some trails on your ride aren't mapped yet. Tap to add them.",
            {"type": "trails_need_mapping", "ride_id": ride_id}
        )
    except Exception as e:
        print(f"Failed to send trails_need_mapping notification: {e}")

def notify_trail_review_ready(user_id: str, ride_id: str, trail_ids: list, trail_names: list):
    try:
        names_str = ", ".join(trail_names[:2])
        if len(trail_names) > 2:
            names_str += f" +{len(trail_names) - 2} more"
        send_push_notification(
            user_id,
            "How was the trail?",
            f"Leave a review for {names_str}.",
            {"type": "trail_review_ready", "ride_id": ride_id, "trail_ids": trail_ids}
        )
    except Exception as e:
        print(f"Failed to send trail_review_ready notification: {e}")

def notify_new_ride(actor_id: str, ride_id: str):
    try:
        actor: UserSchema = getUser(db.session, actor_id)
        actor_name = actor.firstname + " " + actor.lastname if actor else "Someone"
        title = f"{actor_name} just posted"
        all_tokens = get_all_push_tokens(db.session)
        seen_users = set()
        for user_id, _ in all_tokens:
            if user_id == actor_id or user_id in seen_users:
                continue
            seen_users.add(user_id)
            send_push_notification(user_id, title, title, {"type": "post", "user_id": actor_id, "ride_id": ride_id})
    except Exception as e:
        print(f"Failed to push notify all users for new post: {e}")
