import logging
from db.createClient import get_supabase

def removeFollowing(user_id: str, user_to_unfollow_id: str):
    """
    Removes a follow relationship where user_id was following user_to_unfollow_id
    This is the same as removeFollower but with different parameter naming for clarity
    
    Args:
        user_id: The user who wants to unfollow someone
        user_to_unfollow_id: The user to be unfollowed
    """
    supabase = get_supabase()
    try:
        # Check if the relationship exists
        existing = supabase.table('follows').select('*').eq('follower_user_id', user_id).eq('user_being_followed', user_to_unfollow_id).execute()
        
        if not existing.data:
            logging.info(f"No follow relationship exists: {user_id} was not following {user_to_unfollow_id}")
            return {"message": "Follow relationship does not exist", "deleted": False}
        
        # Delete the follow relationship
        resp = supabase.table('follows').delete().eq('follower_user_id', user_id).eq('user_being_followed', user_to_unfollow_id).execute()
        
        logging.info(f"Successfully removed following relationship: {user_id} unfollowed {user_to_unfollow_id}")
        return {
            "message": "Following relationship successfully removed",
            "deleted": True,
            "deleted_relationship": existing.data[0]
        }
        
    except Exception as e:
        logging.error(f"Error removing following relationship: {e}")
        raise Exception(f"Error removing following relationship: {e}")