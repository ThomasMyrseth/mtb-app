from db.createClient import get_supabase

def getUser(user_id):
    """
    Retrieves a user from the 'users' table in Supabase by user_id.

    Args:
        user_id (str): The unique identifier for the user.

    Returns:
        dict: The user data if found, otherwise None.
    """
    supabase = get_supabase()
    response = supabase.table("users").select("*").eq("id", user_id).execute()
    
    if response.data:
        return response.data[0]  # Return the first matching user
    return None  # No user found with the given user_id

def getAllUsers():
    """
    Retrieves all users from the 'users' table in Supabase.

    Returns:
        list: A list of all users.
    """
    supabase = get_supabase()
    response = supabase.table("users").select("*").execute()
    
    if response.data:
        return response.data  # Return the list of users
    return []  # No users found

def getUserByEmail(email):
    """
    Retrieves a user from the 'users' table in Supabase by email.

    Args:
        email (str): The user's email address.

    Returns:
        dict: The user data if found, otherwise None.
    """
    supabase = get_supabase()
    response = supabase.table("users").select("*").eq("email", email).execute()
    
    if response.data:
        return response.data[0]  # Return the first matching user
    return None  # No user found with the given email


def checkIfUserExists(user_id :str):
    """
    Checks if a user exists in the 'users' table in Supabase by email.
    
    Args:
        email (str): The user's email address.
    
    Returns: bool
    """
    supabase = get_supabase()
    response = supabase.table("users").select("*").eq("id", user_id).execute()
    
    if response.data:
        return True  # User exists
    return False  # User does not exist