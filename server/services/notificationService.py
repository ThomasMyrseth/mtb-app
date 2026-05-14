import os
import time
import jwt
import httpx
from db.createClient import get_supabase
supabase = get_supabase()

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
        # Refresh JWT every 45 minutes to be safe
        if self._jwt_token is None or (now - self._jwt_issued_at) > 2700:
            self._jwt_token = jwt.encode(
                {"iss": self.team_id, "iat": int(now)},
                self.auth_key,
                algorithm="ES256",
                headers={"kid": self.key_id}
            )
            # In PyJWT > 2, token is a string. In older versions, bytes.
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
    """
    Looks up tokens for user_id and sends the APNs push notification.
    """
    if not supabase:
        print("Supabase client not initialized.")
        return False
        
    try:
        response = supabase.table("user_push_tokens").select("token").eq("user_id", user_id).execute()
        tokens = [row["token"] for row in response.data]
        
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
            topic = APPLE_BUNDLE_ID
            try:
                client.send_notification(token, payload, topic=topic)
                print(f"Sent push notification to {user_id} token {token[-4:]}")
            except Exception as e:
                print(f"Failed to send to token {token[-4:]}: {repr(e)}")
                success = False
                
        # Also store notification in DB
        try:
            supabase.table("notifications").insert({
                "user_id": user_id,
                "type": custom_data.get("type", "general") if custom_data else "general",
                "title": title,
                "body": body,
                "data_json": custom_data
            }).execute()
        except Exception as e:
            print("Failed to store notification in DB:", e)
            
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
        from db.user.getUser import getUser
        if not supabase: return
        ride_res = supabase.table("ride").select("user_id").eq("id", post_id).single().execute()
        if ride_res and hasattr(ride_res, 'data') and ride_res.data:
            owner_id = ride_res.data.get("user_id")
            if owner_id and owner_id != actor_id:
                actor = getUser(actor_id)
                owner = getUser(owner_id)
                actor_name = actor.get("name", "Someone") if actor else "Someone"
                send_push_notification(owner_id, "New Like", f"{actor_name} liked your post!", {"type": "like", "ride_id": post_id})
    except Exception as e:
        print(f"Failed to send push notification for like: {e}")

def notify_comment(post_id: str, actor_id: str, actor_name: str):
    try:
        from db.user.getUser import getUser
        if not supabase: return
        ride_res = supabase.table("ride").select("user_id").eq("id", post_id).single().execute()
        if ride_res and hasattr(ride_res, 'data') and ride_res.data:
            owner_id = ride_res.data.get("user_id")
            if owner_id and owner_id != actor_id:
                owner = getUser(owner_id)
                send_push_notification(owner_id, "New Comment", f"{actor_name} commented on your post!", {"type": "comment", "ride_id": post_id})
    except Exception as e:
        print(f"Failed to send push notification for comment: {e}")

def notify_follow(actor_id: str, target_id: str):
    try:
        from db.user.getUser import getUser
        actor = getUser(actor_id)
        target = getUser(target_id)
        actor_name = actor.get("name", "Someone") if actor else "Someone"
        send_push_notification(target_id, "New Follower", f"{actor_name} started following you!", {"type": "follow", "user_id": actor_id})
    except Exception as e:
        print(f"Failed to send push notification for follow: {e}")

def notify_new_ride(actor_id: str, ride_id: str):
    try:
        from db.user.getUser import getUser
        from db.followersAndFollowing.queries import get_followers
        from db.database import Database
        actor = getUser(actor_id)
        actor_name = actor.get("name", "Someone") if actor else "Someone"
        with Database().Session() as session:
            followers = get_followers(session, actor_id)
        for f in followers:
            fid = str(f.follows_user)
            send_push_notification(fid, "New Ride", f"{actor_name} just uploaded a new ride!", {"type": "post", "user_id": actor_id})
    except Exception as e:
        print(f"Failed to push notify followers: {e}")
