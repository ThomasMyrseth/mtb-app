import gzip
import json
import logging
import os
from typing import List, Dict, Any, Optional

_IS_DEV = os.environ.get("FLASK_ENV") == "dev"
_STORAGE_BUCKET = os.environ.get("PENDING_RIDES_BUCKET", "pending-rides")
_TMP_DIR = "/tmp"


def save_ride_data(ride_id: str, ride_data: List[Dict[str, Any]]) -> str:
    compressed = gzip.compress(json.dumps(ride_data).encode(), compresslevel=1)
    if _IS_DEV:
        path = f"{_TMP_DIR}/pending_ride_{ride_id}.json.gz"
        with open(path, "wb") as f:
            f.write(compressed)
        logging.info(f"Dev: saved ride_data to {path} ({len(compressed)} bytes)")
        return f"file://{path}"

    from db.createClient import get_supabase
    blob_path = f"{ride_id}/ride_data.json.gz"
    get_supabase().storage.from_(_STORAGE_BUCKET).upload(
        blob_path,
        compressed,
        {"content-type": "application/gzip"},
    )
    ref = f"supabase://{_STORAGE_BUCKET}/{blob_path}"
    logging.info(f"Saved ride_data to Supabase Storage: {ref} ({len(compressed)} bytes)")
    return ref


def load_ride_data(storage_ref: str) -> Optional[List[Dict[str, Any]]]:
    try:
        if storage_ref.startswith("file://"):
            with open(storage_ref[7:], "rb") as f:
                return json.loads(gzip.decompress(f.read()))
        if storage_ref.startswith("supabase://"):
            without_scheme = storage_ref[11:]
            bucket_name, blob_path = without_scheme.split("/", 1)
            from db.createClient import get_supabase
            data = get_supabase().storage.from_(bucket_name).download(blob_path)
            return json.loads(gzip.decompress(data))
    except Exception as e:
        logging.error(f"Failed to load ride data from {storage_ref}: {e}")
    return None


def delete_ride_data(storage_ref: str) -> None:
    try:
        if storage_ref.startswith("file://"):
            os.remove(storage_ref[7:])
        elif storage_ref.startswith("supabase://"):
            without_scheme = storage_ref[11:]
            bucket_name, blob_path = without_scheme.split("/", 1)
            from db.createClient import get_supabase
            get_supabase().storage.from_(bucket_name).remove([blob_path])
    except Exception as e:
        logging.error(f"Failed to delete ride data from {storage_ref}: {e}")
