from db.createClient import get_supabase
from db.user.getUser import getUser

def updateUser(user_id: str, email = None, firstname = None, lastname = None, nationality = None, bio = None, location = None, unit_system = None, profileImage = None, coverImage = None):
    """
    Updates an existing user in the 'users' or creates a new user table in Supabase.
    
    Args:
        user_id (str): The unique identifier for the user.
        email (str, optional): The user's email address.
        firstname (str, optional): The user's first name.
        lastname (str, optional): The user's last name
        nationality (str, optional): The user's
        unit_system (str, optional): The user's unit system (metric/imperial)
        coverImage (str, optional): The file path to the cover image.
    """
    isNewUser = False
    supabase = get_supabase()

    #see if this user exists
    user = getUser(user_id)
    if not user:
        isNewUser = True

    data = {}
    if email is not None:
        data["email"] = email
    if firstname is not None:
        data["firstname"] = firstname
    if lastname is not None:
        data["lastname"] = lastname
    if nationality is not None:
        data["nationality"] = nationality
    if bio is not None:
        data["bio"] = bio
    if location is not None:
        data["location"] = location
    if unit_system is not None:
        data["unit_system"] = unit_system

    #upload the image to supabase storage and get the public url
    if profileImage is not None:
        import os
        # profileImage is now a file path (string)
        filename = os.path.basename(profileImage)
        storage_path = f"public/profile-images/{user_id}/{filename}"

        # Open and read the file
        with open(profileImage, 'rb') as f:
            file_data = f.read()

        supabase.storage.from_("profile-images").upload(storage_path, file_data)
        public_url = supabase.storage.from_("profile-images").get_public_url(storage_path)
        data["profile_image_url"] = public_url

    if coverImage is not None:
        import os
        filename = os.path.basename(coverImage)
        storage_path = f"public/cover-images/{user_id}/{filename}"

        with open(coverImage, 'rb') as f:
            file_data = f.read()

        supabase.storage.from_("profile-images").upload(storage_path, file_data)
        public_url = supabase.storage.from_("profile-images").get_public_url(storage_path)
        data["cover_image_url"] = public_url

    if isNewUser:
        data["id"] = user_id
        response = supabase.table("users").insert(data).execute()
    else:
        response = supabase.table("users").update(data).eq("id", user_id).execute()
    return response