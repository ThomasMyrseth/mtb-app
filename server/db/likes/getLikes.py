from db.createClient import get_supabase


def getLikesFor(rideId :str):

    supabase = get_supabase()

    try:
        response = supabase.table('likes').select('*').eq('ride_id', rideId).execute()
        data = response.data or []
        return data
    except Exception as e:
        import logging
        import traceback
        logging.error(f"[getLikes.py] Error details: {e}", exc_info=True)
        print(f"🔴 [getLikes.py] CRITICAL ERROR:")
        traceback.print_exc()
        raise Exception(f"Error getting likes for ride {rideId}: {e}")
