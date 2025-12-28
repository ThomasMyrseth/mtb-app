import logging
from db.createClient import get_supabase

def removeFollower(follower_user_id: str, user_being_followed_id: str):
    """
    Removes a follow relationship where follower_user_id was following user_being_followed_id
    
    Args:
        follower_user_id: The user who was doing the following
        user_being_followed_id: The user who was being followed
    """
    supabase = get_supabase()
    try:
        # Check if the relationship exists
        existing = supabase.table('follows').select('*').eq('follower_user_id', follower_user_id).eq('user_being_followed', user_being_followed_id).execute()
        
        if not existing.data:
            logging.info(f"No follow relationship exists between {follower_user_id} and {user_being_followed_id}")
            return {"message": "Follow relationship does not exist", "deleted": False}
        
        # Delete the follow relationship
        resp = supabase.table('follows').delete().eq('follower_user_id', follower_user_id).eq('user_being_followed', user_being_followed_id).execute()
        
        logging.info(f"Successfully removed follow relationship: {follower_user_id} unfollowed {user_being_followed_id}")
        return {
            "message": "Follow relationship successfully removed",
            "deleted": True,
            "deleted_relationship": existing.data[0]
        }
        
    except Exception as e:
        logging.error(f"Error removing follower relationship: {e}")
        raise Exception(f"Error removing follower relationship: {e}")