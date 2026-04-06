from db.createClient import get_supabase


def insertCommentFor(rideId :str, userId: str, content: str, userName: str):
    supabase = get_supabase()

    try:
        response = supabase.table('comments').insert({
            "ride_id": rideId,
            "user_id": userId,
            "comment": content,
            "user_name": userName
        }).execute()
        data = response.data or []
        return data
    except Exception as e:
        import logging
        import traceback
        logging.error(f"[insertComments.py] Error details: {e}", exc_info=True)
        print(f"🔴 [insertComments.py] CRITICAL ERROR:")
        traceback.print_exc()
        raise Exception(f"Error getting likes for ride {rideId}: {e}")
