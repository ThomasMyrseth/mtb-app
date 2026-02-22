import os
from apns2.client import APNsClient
from apns2.credentials import TokenCredentials
from apns2.payload import Payload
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

def get_apns_client():
    if not os.path.exists(APPLE_AUTH_KEY_PATH):
        print("APNs Auth Key not found at", APPLE_AUTH_KEY_PATH)
        return None
    try:
        credentials = TokenCredentials(APPLE_AUTH_KEY_PATH, APPLE_KEY_ID, APPLE_TEAM_ID)
        # Use APNsClient with token credentials
        return APNsClient(credentials=credentials, use_sandbox=False, use_alternative_port=False)
    except Exception as e:
        print("Error initializing APNs Client:", e)
        return None

def send_push_notification(user_email: str, title: str, body: str, custom_data: dict = None):
    """
    Looks up tokens for user_email and sends the APNs push notification.
    """
    if not supabase:
        print("Supabase client not initialized.")
        return False
        
    try:
        response = supabase.table("user_push_tokens").select("token").eq("user_email", user_email).execute()
        tokens = [row["token"] for row in response.data]
        
        if not tokens:
            print(f"No tokens found for user: {user_email}")
            return False
            
        client = get_apns_client()
        if not client:
            return False
            
        payload = Payload(alert={"title": title, "body": body}, custom=custom_data or {})
        
        success = True
        for token in tokens:
            topic = APPLE_BUNDLE_ID
            try:
                client.send_notification(token, payload, topic=topic)
                print(f"Sent push notification to {user_email} token {token[-4:]}")
            except Exception as e:
                print(f"Failed to send to token {token[-4:]}: {e}")
                success = False
                
        # Also store notification in DB
        try:
            supabase.table("notifications").insert({
                "user_email": user_email,
                "type": custom_data.get("type", "general") if custom_data else "general",
                "title": title,
                "body": body,
                "data_json": custom_data
            }).execute()
        except Exception as e:
            print("Failed to store notification in DB:", e)
            
        return success
    except Exception as e:
        print(f"Error in send_push_notification: {e}")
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
                owner_email = owner.get("email") if owner else None
                if owner_email:
                    send_push_notification(owner_email, "New Like", f"{actor_name} liked your post!", {"type": "like", "ride_id": post_id})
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
                owner_email = owner.get("email") if owner else None
                if owner_email:
                    send_push_notification(owner_email, "New Comment", f"{actor_name} commented on your post!", {"type": "comment", "ride_id": post_id})
    except Exception as e:
        print(f"Failed to send push notification for comment: {e}")

def notify_follow(actor_id: str, target_id: str):
    try:
        from db.user.getUser import getUser
        actor = getUser(actor_id)
        target = getUser(target_id)
        actor_name = actor.get("name", "Someone") if actor else "Someone"
        target_email = target.get("email") if target else None
        if target_email:
            send_push_notification(target_email, "New Follower", f"{actor_name} started following you!", {"type": "follow", "user_id": actor_id})
    except Exception as e:
        print(f"Failed to send push notification for follow: {e}")

def notify_new_ride(actor_id: str, ride_id: str):
    try:
        from db.user.getUser import getUser
        from db.followersAndFollowing.getFollowers import getFollowersOf
        actor = getUser(actor_id)
        actor_name = actor.get("name", "Someone") if actor else "Someone"
        followers = getFollowersOf(actor_id)
        if followers:
            for f in followers:
                fid = f.get("follower_id") or f.get("id")
                if fid:
                    f_user = getUser(fid)
                    if f_user and f_user.get("email"):
                        send_push_notification(f_user.get("email"), "New Ride", f"{actor_name} just uploaded a new ride!", {"type": "post", "user_id": actor_id})
    except Exception as e:
        print(f"Failed to push notify followers: {e}")
