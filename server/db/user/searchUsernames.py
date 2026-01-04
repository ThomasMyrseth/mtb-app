def search_users(q):
    return supabase.rpc(
        "search_users",
        {"q": q, "lim": 10}
    ).execute().data