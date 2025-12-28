from db.createClient import get_supabase


def removeLikeFromPost(rideId :str, likedByUserId: str):

    supabase = get_supabase()
    
    try:
        response = supabase.rpc("remove_like", { #will also update totalLikes correctly
            "liked_by_user_id": likedByUserId,
            "liked_post_ride_id": rideId  # Pass as-is, SQL function will handle it
        }).execute()
        return True
    except Exception as e:
        raise Exception(f"Error removing like from ride {rideId} by user {likedByUserId}: {e}")
