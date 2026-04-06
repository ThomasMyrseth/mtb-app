from werkzeug.datastructures import FileStorage
from db.createClient import get_supabase

def insertNewUser(user_id: str, email: str, firstname: str, lastname: str, nationality: str="Banana country", profile_image_url :str="", bio :str ="Riding every single day", location :str = "Antarctica"):
    """
    Inserts a new user into the 'users' table in Supabase.
    
    Args:
        user_id (str): The unique identifier for the user.
        email (str): The user's email address.
        username (str): The user's username.
        full_name (str): The user's full name.
        
    Returns:
        dict: The response from the Supabase insert operation.
    """
    supabase = get_supabase()

    response = supabase.table("users").insert({
        "id": user_id,
        "firstname": firstname,
        "lastname": lastname,
        "email": email,
        "nationality": nationality or '',
        "profile_image_url": profile_image_url or '',
        "bio": bio or '',
        "location": location or 'Antarctica'
    }).execute()
    
    # Extract and return only the inserted row for JSON serialization
    inserted = response.data
    if not inserted:
        raise ValueError("insertNewUser: no rows returned")
    return inserted[0]

def upload_profile_picture(user_id: str, image: FileStorage) -> str:
    """
    Uploads the user's profile picture to Supabase Storage and returns the public URL.
    
    Args:
        user_id (str): The unique identifier for the user.
        image (FileStorage): The uploaded image file.
        
    Returns:
        str: Public URL for the image
    """
    supabase = get_supabase()
    
    # Check that mimetype is valid
    mimetype = image.mimetype
    if mimetype not in ['image/jpeg', 'image/png', 'image/jpg']:
        raise ValueError("Image must be a .jpeg, .png, or .jpg file")
    
    ext = mimetype.split('/')[-1]
    path = f"{user_id}/profile_picture.{ext}"

    # Read the file content
    file_bytes = image.read()
    image.seek(0)  # Reset stream just in case

    # Upload to Supabase storage
    try:
        supabase.storage.from_("profile-images").upload(path, file_bytes, content_type=mimetype)
    except Exception as e:
        import logging
        import traceback
        logging.error(f"[insertNewUser.py] Error details: {e}", exc_info=True)
        print(f"🔴 [insertNewUser.py] CRITICAL ERROR:")
        traceback.print_exc()
        raise ValueError(f"Failed to upload image to storage: {e}")

    # Get the public URL
    result = supabase.storage.from_("profile-images").get_public_url(path)
    public_url = result.get('public_url')
    if not public_url:
        raise ValueError("Failed to get public URL from Supabase")
    
    return public_url