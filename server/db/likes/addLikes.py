from db.createClient import get_supabase


def addLikeToPost(rideId :str, likedByUserId: str): #rideId is the same as postId
    supabase = get_supabase()

    try:
        response = supabase.rpc("add_like", { #will also update totalLikes correctly
            "liked_by_user_id": likedByUserId,
            "liked_post_ride_id": rideId  # Pass as-is, SQL function will handle it
        }).execute()

        return True
    except Exception as e:
        import logging
        import traceback
        logging.error(f"[addLikes.py] Error details: {e}", exc_info=True)
        print(f"🔴 [addLikes.py] CRITICAL ERROR:")
        traceback.print_exc()
        raise Exception(f"Error adding like to ride {rideId} by user {likedByUserId}: {e}")

