from datetime import datetime, timezone
from db.createClient import get_supabase
from db.user.database import User
from sqlalchemy import select
from sqlalchemy.orm import Session
from .schema import UserSchema
import os

def updateUser(session: Session, user_id: str, email=None, firstname=None, lastname=None, nationality=None, bio=None, location=None, unit_system=None, profileImage=None, coverImage=None) -> UserSchema:
    supabase = get_supabase()
    user: User | None = session.execute(select(User).where(User.id == user_id)).scalar_one_or_none()

    if user is None:
        user = User(id=user_id, created_at=datetime.now(timezone.utc))
        session.add(user)

    if profileImage is not None:
        filename = os.path.basename(profileImage)
        storage_path = f"public/profile-images/{user_id}/{filename}"
        with open(profileImage, 'rb') as f:
            file_data = f.read()
        supabase.storage.from_("profile-images").upload(storage_path, file_data)
        user.profile_image_url = supabase.storage.from_("profile-images").get_public_url(storage_path)

    if coverImage is not None:
        filename = os.path.basename(coverImage)
        storage_path = f"public/cover-images/{user_id}/{filename}"
        with open(coverImage, 'rb') as f:
            file_data = f.read()
        supabase.storage.from_("cover-images").upload(storage_path, file_data)
        user.cover_image_url = supabase.storage.from_("cover-images").get_public_url(storage_path)

    if firstname is not None:
        user.firstname = firstname
    if lastname is not None:
        user.lastname = lastname
    if email is not None:
        user.email = email
    if nationality is not None:
        user.nationality = nationality
    if bio is not None:
        user.bio = bio
    if location is not None:
        user.location = location
    if unit_system is not None:
        user.unit_system = unit_system

    session.commit()
    session.refresh(user)

    return UserSchema.model_validate(user)