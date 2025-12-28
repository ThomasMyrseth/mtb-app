
from typing import Optional
from db.createClient import get_supabase

def upsertNewUser(user_id: str, email: Optional[str]=None, firstname: Optional[str]=None, lastname: Optional[str]=None, nationality: Optional[str]=None, profile_image_url :Optional[str]=None, bio :Optional[str]=None, location :Optional[str] = "Antarctica"):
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
    
    #construct the data dictionary with only provided fields
    data = {"id": user_id}
    if firstname is not None:
        data["firstname"] = firstname
    if lastname is not None:
        data["lastname"] = lastname
    if email is not None:
        data["email"] = email
    if nationality is not None:
        data["nationality"] = nationality
    if profile_image_url is not None:
        data["profile_image_url"] = profile_image_url
    if bio is not None:
        data["bio"] = bio
    if location is not None:
        data["location"] = location

    response = supabase.table("users").upsert(data).execute()
    

    if not response:    
        raise ValueError("upsert user error: no response from supabase")
    return True