import os
import logging
from turtle import pos
from typing import List, Dict, Optional, Any

from click import group
from db.createClient import supabase


def deleteComment(comment_id :str, user_id: str):

    try:
        response = supabase.table('comments').delete().eq('id', comment_id, 'user_id', user_id).execute()
        return True
    except Exception as e:
        raise Exception(f"Error deleting comment {comment_id}: {e}")
