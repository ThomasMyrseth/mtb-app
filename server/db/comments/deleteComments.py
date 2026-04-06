from db.createClient import get_supabase


def deleteComment(comment_id :str, user_id: str):
    supabase = get_supabase()

    try:
        response = supabase.table('comments').delete().eq('id', comment_id, 'user_id', user_id).execute()
        return True
    except Exception as e:
        import logging
        import traceback
        logging.error(f"[deleteComments.py] Error details: {e}", exc_info=True)
        print(f"🔴 [deleteComments.py] CRITICAL ERROR:")
        traceback.print_exc()
        raise Exception(f"Error deleting comment {comment_id}: {e}")
