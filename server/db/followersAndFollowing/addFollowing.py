import logging
from db.createClient import get_supabase

def addFollowing(user_id: str, user_to_follow_id: str):
    """
    Creates a follow relationship where user_id follows user_to_follow_id
    This is the same as addFollower but with different parameter naming for clarity
    
    Args:
        user_id: The user who wants to follow someone
        user_to_follow_id: The user to be followed
    """
    supabase = get_supabase()
    
    try:
        # Check if the relationship already exists
        existing = supabase.table('follows').select('*').eq('follows_user', user_id).eq('user_being_followed', user_to_follow_id).execute()
        
        if existing.data:
            logging.info(f"Follow relationship already exists: {user_id} already follows {user_to_follow_id}")
            return existing.data[0]
        
        # Prevent self-following
        if user_id == user_to_follow_id:
            raise Exception("Users cannot follow themselves")
        
        # Create the follow relationship
        resp = supabase.table('follows').insert({
            'follower_user_id': user_id,
            'user_being_followed': user_to_follow_id
        }).execute()
        
        logging.info(f"Successfully created following relationship: {user_id} now follows {user_to_follow_id}")
        return resp.data[0] if resp.data else None
        
    except Exception as e:
        logging.error(f"Error adding following relationship: {e}")
        raise Exception(f"Error adding following relationship: {e}")