import logging
from db.createClient import get_supabase

def addFollower(follower_user_id: str, user_being_followed_id: str):
    """
    Creates a follow relationship where follower_user_id follows user_being_followed_id
    
    Args:
        follower_user_id: The user who is doing the following
        user_being_followed_id: The user being followed
    """
    supabase = get_supabase()

    try:
        # Check if the relationship already exists
        existing = supabase.table('follows').select('*').eq('follower_user_id', follower_user_id).eq('user_being_followed', user_being_followed_id).execute()
        
        if existing.data:
            logging.info(f"Follow relationship already exists between {follower_user_id} and {user_being_followed_id}")
            return existing.data[0]
        
        # Create the follow relationship
        resp = supabase.table('follows').insert({
            'follower_user_id': follower_user_id,
            'user_being_followed': user_being_followed_id
        }).execute()
        
        logging.info(f"Successfully created follow relationship: {follower_user_id} follows {user_being_followed_id}")
        return resp.data[0] if resp.data else None
        
    except Exception as e:
        logging.error(f"Error adding follower relationship: {e}")
        raise Exception(f"Error adding follower relationship: {e}")