from db.createClient import supabase


def getLikesFor(rideId :str):

    try:
        response = supabase.table('likes').select('*').eq('ride_id', rideId).execute()
        data = response.data or []
        return data
    except Exception as e:
        raise Exception(f"Error getting likes for ride {rideId}: {e}")
