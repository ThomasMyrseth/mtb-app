import logging
from db.createClient import get_supabase

def getFollowersOf(userId: str):
    supabase = get_supabase()
    try:
        # Get all followers of the specified user
        resp = supabase.table('follows').select('*').eq('user_being_followed', userId).order('created_at').execute()
        return resp.data
    except Exception as e:
        logging.error(f"Error getting followers: {e}")
        raise Exception(f"Error getting followers {e}")