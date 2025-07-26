from db.createClient import supabase

def insertNewUser(user_id: str, email: str, firstname: str, lastname: str, nationality: str):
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
    response = supabase.table("users").insert({
        "id": user_id,
        "firstname": firstname,
        "lastname": lastname,
        "email": email,
        "nationality": nationality or ''
    }).execute()
    
    # Extract and return only the inserted row for JSON serialization
    inserted = response.data
    if not inserted:
        raise ValueError("insertNewUser: no rows returned")
    return inserted[0]