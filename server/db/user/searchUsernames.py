from db.createClient import get_supabase

def search_users(q):
    supabase = get_supabase()

    return supabase.rpc(
        "search_users",
        {"q": q, "lim": 10}
    ).execute().data