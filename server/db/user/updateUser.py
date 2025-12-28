from db.createClient import get_supabase

def updateUser(user_id: str, email = None, firstname = None, lastname = None, nationality = None, bio = None, location = None, profileImage = None):
    """
    Updates an existing user in the 'users' table in Supabase.
    
    Args:
        user_id (str): The unique identifier for the user.
        email (str, optional): The user's email address.
        firstname (str, optional): The user's first name.
        lastname (str, optional): The user's last name
        nationality (str, optional): The user's
    """

    supabase = get_supabase()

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

    response = supabase.table("users").update(data).eq("id", user_id).execute()
    return response