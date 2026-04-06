from db.createClient import get_supabase


def getCommentsFor(rideId :str):
    supabase = get_supabase()

    try:
        response = supabase.table('comments').select('*').eq('ride_id', rideId).execute()
        data = response.data or []
        return data
    except Exception as e:
        import logging
        import traceback
        logging.error(f"[getComments.py] Error details: {e}", exc_info=True)
        print(f"🔴 [getComments.py] CRITICAL ERROR:")
        traceback.print_exc()
        raise Exception(f"Error getting likes for ride {rideId}: {e}")
