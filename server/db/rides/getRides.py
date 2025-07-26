import os
from db.createClient import supabase

def getMyRides(user_id):
    # Read Supabase config from env
    BUCKET_NAME = os.getenv("SUPABASE_RIDE_STORAGE_BUCKET", "ride-images")

    # Step 1: fetch rides
    try:
        resp = supabase.table("ride") \
                       .select("*") \
                       .eq("user_id", user_id) \
                       .execute()
        rides = resp.data or []
    except Exception as e:
        print(f"Error retrieving rides: {e}")
        return None

    # Step 2: for each ride, list storage files and build public URLs
    for ride in rides:
        ride_id = ride.get("id")
        if not ride_id:
            # no ID? skip images
            ride["imageUrls"] = []
            continue

        folder = f"{user_id}/{ride_id}"
        try:
            files = supabase.storage.from_(BUCKET_NAME).list(folder)
            image_urls = []
            for f in files:
                path = f"{folder}/{f['name']}"
                url = supabase.storage.from_(BUCKET_NAME) \
                                     .get_public_url(path) \
                                     .get("publicURL")
                if url:
                    image_urls.append(url)
        except Exception as e:
            print(f"Error generating URLs for ride {ride_id}: {e}")
            image_urls = []

        ride["imageUrls"] = image_urls

    return rides