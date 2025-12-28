import supabase
from db.createClient import get_supabase


def getCommentsFor(rideId :str):
    supabase = get_supabase()

    try:
        response = supabase.table('comments').select('*').eq('ride_id', rideId).execute()
        data = response.data or []
        return data
    except Exception as e:
        raise Exception(f"Error getting likes for ride {rideId}: {e}")
