from db.createClient import supabase

def updateUser(user_id: str, email = None, firstname = None, lastname = None, nationality = None):
    """
    Updates an existing user in the 'users' table in Supabase.
    
    Args:
        user_id (str): The unique identifier for the user.
        email (str, optional): The user's email address.
        firstname (str, optional): The user's first name.
        lastname (str, optional): The user's last name
        nationality (str, optional): The user's
    """

    data = {}
    if email is not None:
        data["email"] = email
    if firstname is not None:
        data["firstname"] = firstname
    if lastname is not None:
        data["lastname"] = lastname
    if nationality is not None:
        data["nationality"] = nationality

    response = supabase.table("users").update(data).eq("id", user_id).execute()
    return response